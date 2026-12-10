local actions = require("poker/core/engine/actions")
local view = require("poker/core/engine/view")
local kit = require("academy/kit")
local table_spot = require("academy/table_spot")

-- The first levels have few different questions, so they stay short instead of repeating.
local family = { id = "positions", counts = { 10, 10, 20, 25, 25 } }

local SEATS = 6
local MIN_MOVES, MOVE_SPREAD = 6, 4
local RAISE_ROLL, FOLD_ROLL, ROLLS = 1, 2, 4
local OPEN_IN_BLINDS, SHORT_IN_BLINDS = 3, 2

local function seat_step(ask, answer, explain)
    return { kind = "seat", ask = kit.text(ask), accept = { answer }, explain = explain }
end

local function any_hero(rng)
    return table_spot.new(rng, kit.pick(table_spot.PREFLOP_ORDER, rng))
end

local NAMED_SEATS = {
    { ask = "ex.positions.button.ask", explain = "ex.positions.button.explain", answer = "btn" },
    { ask = "ex.positions.smallBlind.ask", explain = "ex.positions.smallBlind.explain", answer = "sb" },
    { ask = "ex.positions.bigBlind.ask", explain = "ex.positions.bigBlind.explain", answer = "bb" },
    { ask = "ex.positions.firstPreflop.ask", explain = "ex.positions.firstPreflop.explain", answer = "utg" },
}

local function named_seat(rng, n)
    local question = kit.rotate(NAMED_SEATS, n)
    local step = seat_step(question.ask, question.answer, kit.text(question.explain))
    return { scene = table_spot.scene(rng, any_hero(rng)), steps = { step } }
end

local function index_of(list, value)
    for i, item in ipairs(list) do
        if item == value then return i end
    end
end

local NEIGHBORS = {
    { ask = "ex.positions.after.ask", explain = "ex.positions.after.explain", offset = 1 },
    { ask = "ex.positions.before.ask", explain = "ex.positions.before.explain", offset = -1 },
}

local function neighbor(rng, n)
    local question = kit.rotate(NEIGHBORS, n)
    local spot = any_hero(rng)
    local at = index_of(table_spot.PREFLOP_ORDER, spot.hero) + question.offset
    local answer = table_spot.PREFLOP_ORDER[at]
    if not answer then return nil end
    local explain = kit.text(question.explain, { seat = view.POSITION_LABELS[answer] })
    return { scene = table_spot.scene(rng, spot), steps = { seat_step(question.ask, answer, explain) } }
end

local function to_act_exercise(rng, spot, st, flop, explain_key, all_in)
    local answer = table_spot.to_act(st)
    local explain = kit.text(explain_key, { seat = view.POSITION_LABELS[answer], allIn = all_in })
    return {
        scene = table_spot.scene(rng, spot, flop),
        steps = { seat_step("ex.positions.toAct.ask", answer, explain) },
    }
end

local function checked_flop(rng)
    local spot = any_hero(rng)
    local st = table_spot.open(spot, true)
    for _ = 1, rng:next_int(SEATS - 1) do st = table_spot.record(spot, st, "check") end
    return to_act_exercise(rng, spot, st, true, "ex.positions.toAct.flop")
end

-- One bet and one raise at most, in usual sizes, so the round looks like a real one.
local function random_move(rng, legal, seen, blind)
    local roll = rng:next_int(ROLLS)
    if roll == RAISE_ROLL and not seen.raise then
        local size = blind * OPEN_IN_BLINDS
        if legal.bet then return "bet", math.min(legal.bet.max, size) end
        if legal.raise then return "raise", math.min(legal.raise.max, math.max(legal.raise.min, size)) end
    end
    if legal.check then return "check" end
    if roll == FOLD_ROLL then return "fold" end
    return "call"
end

local function next_move(rng, st, spot, short, seen)
    local legal = actions.legal(st)
    if table_spot.to_act(st) == short and legal.call and legal.all_in then return "all_in", legal.all_in end
    return random_move(rng, legal, seen, spot.blinds[2])
end

-- Plays random legal moves and returns nothing if the round closes before they run out.
local function play_round(rng, spot, flop, short)
    local st = table_spot.open(spot, flop)
    local street, seen, last = st.street, {}, nil
    for _ = 1, MIN_MOVES - 1 + rng:next_int(MOVE_SPREAD) do
        local kind, amount = next_move(rng, st, spot, short, seen)
        last = table_spot.to_act(st)
        st = table_spot.record(spot, st, kind, amount)
        seen[kind] = true
        if st.street ~= street or not st.to_act then return nil end
    end
    return st, seen, last
end

local function preflop_round(rng)
    local spot = any_hero(rng)
    local st, seen = play_round(rng, spot, false)
    if not (st and seen.fold and seen.raise) then return nil end
    return to_act_exercise(rng, spot, st, false, "ex.positions.toAct.preflop")
end

-- True when going around the table from last reaches seat before it reaches the player to act.
local function skipped(seat, last, actor)
    local order = table_spot.POSTFLOP_ORDER
    local at = index_of(order, last)
    for step = 1, SEATS - 1 do
        local position = order[(at - 1 + step) % SEATS + 1]
        if position == actor then return false end
        if position == seat then return true end
    end
    return false
end

local function all_in_round(rng)
    local spot = any_hero(rng)
    local short = kit.pick(table_spot.POSTFLOP_ORDER, rng)
    spot.stacks = { [short] = spot.blinds[2] * SHORT_IN_BLINDS }
    local st, seen, last = play_round(rng, spot, true, short)
    if not (st and seen.all_in and skipped(short, last, table_spot.to_act(st))) then return nil end
    return to_act_exercise(rng, spot, st, true, "ex.positions.toAct.allIn", view.POSITION_LABELS[short])
end

local LEVELS = { named_seat, neighbor, checked_flop, preflop_round, all_in_round }

family.signature = table_spot.shape

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
