-- Plays a scene's table through the real betting engine, so every rules answer comes from it.
local cards = require("poker/core/cards")
local reducer = require("poker/core/engine/reducer")
local state = require("poker/core/engine/state")
local kit = require("academy/kit")

local table_spot = {}

local SEATS = 6
local STACK_IN_BLINDS = 100
local BLINDS = { { 5, 10 }, { 10, 20 }, { 25, 50 }, { 50, 100 } }
local SEAT_OF = { btn = 1, sb = 2, bb = 3, utg = 4, mp = 5, co = 6 }
local FLOP_CARDS = 3

table_spot.PREFLOP_ORDER = { "utg", "mp", "co", "btn", "sb", "bb" }
table_spot.POSTFLOP_ORDER = { "sb", "bb", "utg", "mp", "co", "btn" }

local POSITION_OF = {}
for position, seat in pairs(SEAT_OF) do POSITION_OF[seat] = position end

function table_spot.new(rng, hero)
    local blinds = kit.pick(BLINDS, rng)
    return { hero = hero, blinds = { blinds[1], blinds[2] }, stack = blinds[2] * STACK_IN_BLINDS }
end

function table_spot.to_act(st)
    return POSITION_OF[st.to_act]
end

function table_spot.hero_committed(st, spot)
    return st.players[SEAT_OF[spot.hero]].committed
end

function table_spot.apply(st, kind, amount)
    return assert(reducer.apply(st, st.to_act, { type = kind, amount = amount }))
end

local function limp_to_flop(st)
    for _ = 1, SEATS - 1 do st = table_spot.apply(st, "call") end
    return table_spot.apply(st, "check")
end

-- A flop starts after everyone limps, so each stack is set one big blind above what it is on the flop.
function table_spot.open(spot, flop)
    local seats = {}
    for _, position in ipairs(table_spot.PREFLOP_ORDER) do
        local stack = spot.stacks and spot.stacks[position] or spot.stack
        seats[#seats + 1] = { seat = SEAT_OF[position], stack = flop and stack + spot.blinds[2] or stack }
    end
    local config = { seats = SEATS, small_blind = spot.blinds[1], big_blind = spot.blinds[2], ante = 0 }
    local st = state.new_hand(config, seats, SEAT_OF.btn, cards.deck(), 1)
    return flop and limp_to_flop(st) or st
end

-- Applies a move for whoever is to act and writes it into the scene.
function table_spot.record(spot, st, kind, amount)
    spot.actions = spot.actions or {}
    spot.actions[#spot.actions + 1] = { table_spot.to_act(st), kind, amount }
    return table_spot.apply(st, kind, amount)
end

local function passive_move(st, flop)
    if flop and st.current_bet == 0 then return "check" end
    return "fold"
end

-- Plays until it is the hero's turn. plan maps a position to its one move, and the rest check or fold.
function table_spot.until_hero(spot, flop, plan)
    local st = table_spot.open(spot, flop)
    local pending = {}
    for position, move in pairs(plan) do pending[position] = move end
    while table_spot.to_act(st) ~= spot.hero or next(pending) do
        local position = table_spot.to_act(st)
        local move = pending[position] or { passive_move(st, flop) }
        pending[position] = nil
        st = table_spot.record(spot, st, move[1], move[2])
    end
    return st
end

-- What makes a table question new when chip sizes and flop cards do not change its answer.
function table_spot.shape(exercise)
    local spot = exercise.scene.table
    local parts = { exercise.steps[1].ask.key, spot.hero, exercise.scene.board and "flop" or "preflop" }
    for _, move in ipairs(spot.actions or {}) do parts[#parts + 1] = move[1] .. " " .. move[2] end
    return table.concat(parts, ",")
end

function table_spot.scene(rng, spot, flop)
    local scene = { table = spot }
    if flop then scene.board = cards.text((kit.deal(rng, FLOP_CARDS))) end
    return scene
end

return table_spot
