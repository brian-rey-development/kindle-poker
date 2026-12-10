local action_kinds = require("poker/core/engine/action_kinds")
local cards = require("poker/core/cards")
local event_types = require("poker/core/engine/event_types")
local state = require("poker/core/engine/state")
local reducer = require("poker/core/engine/reducer")
local util = require("poker/core/util")

local replay = {}

local function push_all(deck, used, dealt)
    for _, card in ipairs(dealt) do
        used[card] = true
        deck[#deck + 1] = card
    end
end

-- The engine deals the holes in seat order and then every street from the top of the deck.
local function build_deck(log)
    local deck, used = {}, {}
    for _, kind in ipairs({ event_types.HOLE_DEALT, event_types.STREET_DEALT }) do
        for _, event in ipairs(log) do
            if event.type == kind then
                push_all(deck, used, event.cards)
            end
        end
    end
    for card = 0, cards.DECK_SIZE - 1 do
        if not used[card] then
            deck[#deck + 1] = card
        end
    end
    return deck
end

local function seat_stacks(stacks)
    local out = {}
    for seat, stack in ipairs(stacks) do
        if stack > 0 then
            out[#out + 1] = { seat = seat, stack = stack }
        end
    end
    return out
end

local function start(log)
    local first = log[1]
    if type(first) ~= "table" or first.type ~= event_types.HAND_STARTED then
        return util.fail("invalid_record")
    end
    local ok, st = pcall(state.new_hand, first.config, seat_stacks(first.stacks), first.button,
        build_deck(log), first.hand_number)
    if not ok then
        return util.fail("invalid_record", st)
    end
    return st
end

local function action_of(event)
    local is_raise = action_kinds.AGGRESSIVE[event.action]
    if is_raise and event.all_in then
        return { type = action_kinds.ALL_IN }
    end
    return { type = event.action, amount = is_raise and event.to or nil }
end

local function group_events(log)
    local groups, current = { {} }, 1
    for _, event in ipairs(log) do
        if event.type == event_types.ACTED then
            current = current + 1
            groups[current] = {}
        end
        local group = groups[current]
        group[#group + 1] = event
    end
    return groups
end

local function same_outcome(recorded, produced)
    local first = produced[1]
    return first.type == event_types.ACTED and first.seat == recorded.seat and first.to == recorded.to
        and first.added == recorded.added
end

local function step(before, group)
    local recorded = group[1]
    local after, produced = reducer.apply(before, recorded.seat, action_of(recorded))
    if not after or not same_outcome(recorded, produced) then
        return util.fail("replay_mismatch", recorded)
    end
    return { before = before, after = after, events = group, acted = recorded }
end

-- Frame 1 holds everything the deal produced. Every later frame starts with one acted event, and
-- `before` is the state its seat had to decide in, so a review can rebuild what that seat saw.
function replay.frames(log)
    local initial, err = start(log)
    if not initial then
        return nil, err
    end
    local groups = group_events(log)
    local frames = { { after = initial, events = groups[1] } }
    for i = 2, #groups do
        local frame, step_err = step(frames[i - 1].after, groups[i])
        if not frame then
            return nil, step_err
        end
        frames[i] = frame
    end
    return frames
end

return replay
