-- Scripted-hand helpers for the engine specs: stacked decks and compact action scripts.
local cards = require("poker/core/cards")
local random_play = require("support/random_play")
local reducer = require("poker/core/engine/reducer")
local state = require("poker/core/engine/state")

local harness = {}

random_play.install_evaluator()

harness.C = function(text)
    return (assert(cards.parse(text)))
end

function harness.config(overrides)
    local config = { seats = 6, small_blind = 5, big_blind = 10, ante = 0 }
    for k, v in pairs(overrides or {}) do
        config[k] = v
    end
    return config
end

local function sorted_seats(map)
    local seats = {}
    for seat in pairs(map) do
        seats[#seats + 1] = seat
    end
    table.sort(seats)
    return seats
end

-- holes is { [seat] = "As Kd" }. Seats are dealt in ascending order, then the board, then the rest.
function harness.deck(holes, board)
    local deck, used = {}, {}
    local function push(text)
        for _, card in ipairs(assert(cards.parse_list(text))) do
            assert(not used[card], "duplicate card " .. cards.format(card))
            used[card] = true
            deck[#deck + 1] = card
        end
    end
    for _, seat in ipairs(sorted_seats(holes)) do
        push(holes[seat])
    end
    push(board or "")
    for card = 0, 51 do
        if not used[card] then
            deck[#deck + 1] = card
        end
    end
    return deck
end

-- stacks is { [seat] = chips }. Every seated seat needs a hole entry.
function harness.hand(spec)
    local seat_stacks = {}
    for _, seat in ipairs(sorted_seats(spec.stacks)) do
        seat_stacks[#seat_stacks + 1] = { seat = seat, stack = spec.stacks[seat] }
    end
    local deck = harness.deck(spec.holes, spec.board)
    local config = harness.config(spec.config)
    return state.new_hand(config, seat_stacks, spec.button or seat_stacks[1].seat, deck, spec.number or 1)
end

local function parse_step(text)
    local seat, kind, amount = text:match("^(%d+)%s+([%a_]+)%s*(%d*)$")
    local action = { type = kind, amount = tonumber(amount) }
    return tonumber(seat), action
end

function harness.act(st, seat, action)
    local next_state, events = reducer.apply(st, seat, action)
    assert(next_state, "rejected: " .. tostring(events and events.code))
    return next_state, events
end

-- steps look like "3 call", "1 raise 30" or "2 all_in". Returns the final state and every event.
function harness.play(st, steps)
    local all = {}
    for _, text in ipairs(steps) do
        local seat, action = parse_step(text)
        local events
        st, events = harness.act(st, seat, action)
        for _, event in ipairs(events) do
            all[#all + 1] = event
        end
    end
    return st, all
end

function harness.of_type(events, event_type)
    local out = {}
    for _, event in ipairs(events) do
        if event.type == event_type then
            out[#out + 1] = event
        end
    end
    return out
end

function harness.stacks_by_seat(st)
    local out = {}
    for _, p in ipairs(st.players) do
        if p.status ~= "out" then
            out[p.seat] = p.stack
        end
    end
    return out
end

return harness
