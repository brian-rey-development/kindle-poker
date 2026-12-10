local action_kinds = require("poker/core/engine/action_kinds")
local event_types = require("poker/core/engine/event_types")
local hand_log = require("poker/core/engine/hand_log")
local state = require("poker/core/engine/state")

local facts = {}

local CALL, FOLD = action_kinds.CALL, action_kinds.FOLD
local PUTS_MONEY_IN = { [CALL] = true, [action_kinds.BET] = true, [action_kinds.RAISE] = true }
local AGGRESSIVE = action_kinds.AGGRESSIVE

local function on_started(f, event)
    f.big_blind = event.config.big_blind
    f.start_stack = event.stacks[f.seat]
end

local function on_hole(f, event)
    if event.seat == f.seat then
        f.dealt, f.hole = true, event.cards
    end
end

local function on_preflop_action(f, event)
    f.vpip = f.vpip or PUTS_MONEY_IN[event.action] == true
    f.pfr = f.pfr or AGGRESSIVE[event.action] == true
end

local function on_postflop_action(f, event)
    if AGGRESSIVE[event.action] then
        f.aggressive = f.aggressive + 1
    elseif event.action == CALL then
        f.calls = f.calls + 1
    end
end

local function on_acted(f, event)
    if event.seat ~= f.seat then
        return
    end
    f.folded = f.folded or event.action == FOLD
    if f.street == state.PREFLOP then
        on_preflop_action(f, event)
    else
        on_postflop_action(f, event)
    end
end

local function on_street(f, event)
    f.street = event.street
    f.saw_flop = f.saw_flop or (event.street == state.FLOP and f.dealt and not f.folded)
end

local function on_shown(f, event)
    f.showdown = f.showdown or event.seat == f.seat
end

local function on_awarded(f, event)
    f.pot = f.pot + event.amount
end

local function on_rake(f, event)
    f.pot = f.pot + event.amount
end

local function on_ended(f, event)
    f.end_stack = event.stacks[f.seat]
end

local HANDLERS = {
    [event_types.HAND_STARTED] = on_started,
    [event_types.HOLE_DEALT] = on_hole,
    [event_types.ACTED] = on_acted,
    [event_types.STREET_DEALT] = on_street,
    [event_types.SHOWN] = on_shown,
    [event_types.POT_AWARDED] = on_awarded,
    [event_types.RAKE_TAKEN] = on_rake,
    [event_types.HAND_ENDED] = on_ended,
}

local function blank(seat)
    return {
        seat = seat, street = state.PREFLOP, dealt = false, folded = false, vpip = false, pfr = false,
        aggressive = 0, calls = 0, saw_flop = false, showdown = false, pot = 0,
    }
end

-- Reads one hand log from the point of view of a seat. Pots count what was awarded plus the rake.
function facts.summarize(log, seat)
    local f = blank(seat)
    for _, event in ipairs(log) do
        local handler = HANDLERS[event.type]
        if handler then
            handler(f, event)
        end
    end
    f.winners = hand_log.winners(log)
    f.net = (f.end_stack or f.start_stack or 0) - (f.start_stack or 0)
    return f
end

function facts.dealt_seats(log)
    local seats = {}
    for _, event in ipairs(log) do
        if event.type == event_types.HOLE_DEALT then
            seats[event.seat] = true
        end
    end
    return seats
end

return facts
