local evaluator = require("poker/core/evaluator")
local session = require("poker/core/engine/session")
local util = require("poker/core/util")
local view = require("poker/core/engine/view")

local hand_record = {}

local VERSION = 1
local POSITION_LABELS = { btn = "BTN", sb = "SB", bb = "BB", utg = "UTG", mp = "HJ", co = "CO" }

local function copy_value(value)
    if type(value) == "number" and (value ~= value or value == math.huge or value == -math.huge) then
        return 0
    end
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for key, item in pairs(value) do
        out[key] = copy_value(item)
    end
    return out
end

-- Bot reasons are never shown, so they stay out of the saved hand and keep the history file small.
local function plain_event(event)
    local out = copy_value(event)
    out.reason = nil
    return out
end

local function plain_events(log)
    local events = {}
    for index, event in ipairs(log) do
        events[index] = plain_event(event)
    end
    return events
end

local function seat_entry(info)
    return { seat = info.seat, name = info.name, character_id = info.character_id }
end

-- The profile and the difficulty of a rival are not part of what a hand record keeps.
local function public_roster(roster)
    local out = {}
    for index, info in ipairs(roster) do
        out[index] = seat_entry(info)
    end
    return out
end

local function first_event(events, kind, seat)
    for _, event in ipairs(events) do
        if event.type == kind and (seat == nil or event.seat == seat) then
            return event
        end
    end
end

-- The seat map of the deal is rebuilt from the first event, because a seat that busts in this hand
-- would otherwise shift every label.
local function position_label(events, seat)
    local started = first_event(events, "hand_started")
    if not started then
        return nil
    end
    local players = {}
    for index, stack in ipairs(started.stacks) do
        players[index] = { status = stack > 0 and "active" or "out" }
    end
    local label = view.positions({ button = started.button, players = players })[seat]
    return label and POSITION_LABELS[label] or nil
end

local function showdown_hand(events, seat)
    local shown = first_event(events, "shown", seat)
    return shown and evaluator.category(shown.hand_value) or nil
end

local function pot_total(events)
    local total = 0
    for _, event in ipairs(events) do
        if event.type == "pot_awarded" then
            total = total + event.amount
        end
    end
    return total
end

local function went_all_in(events, seat)
    for _, event in ipairs(events) do
        if event.type == "acted" and event.seat == seat and event.all_in then
            return true
        end
    end
    return false
end

-- Every field of the context is optional, because hands saved before it existed carry none of them.
local function context_of(events, meta)
    local seat = meta.hero_seat or session.HUMAN_SEAT
    return {
        venue_id = meta.venue_id, day = meta.day, run_id = meta.run_id, position = position_label(events, seat),
        hero_hand = showdown_hand(events, seat), pot = pot_total(events), hero_all_in = went_all_in(events, seat),
    }
end

-- id is unique inside a career, hand_number only inside a table. meta is the optional table context.
function hand_record.build(id, hand, mode_kind, roster, meta)
    local events = plain_events(hand.log)
    local out = {
        version = VERSION,
        id = id,
        hand_number = hand.hand_number,
        mode = mode_kind,
        roster = public_roster(roster),
        events = events,
    }
    for key, value in pairs(meta and context_of(events, meta) or {}) do
        out[key] = value
    end
    return out
end

local function kept_review(decision)
    return {
        street = decision.street, chosen = copy_value(decision.chosen), verdict = decision.verdict,
        equity = copy_value(decision.equity), pot_odds = copy_value(decision.pot_odds),
        explain = copy_value(decision.explain),
    }
end

-- A review that cannot be computed leaves the record as it was. It keeps what the screens read, and
-- numbers that a file cannot hold become zero.
function hand_record.with_review(record, review)
    local out = util.copy(record)
    if review then
        out.review = {}
        for index, decision in ipairs(review) do
            out.review[index] = kept_review(decision)
        end
    end
    return out
end

return hand_record
