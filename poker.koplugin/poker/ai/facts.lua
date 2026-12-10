local action_kinds = require("poker/core/engine/action_kinds")
local event_types = require("poker/core/engine/event_types")
local state = require("poker/core/engine/state")
local statuses = require("poker/core/engine/statuses")

local facts = {}

local AGGRESSIVE = action_kinds.AGGRESSIVE

local function new_scan(view)
    return {
        street = state.PREFLOP,
        pot = 0,
        bet = view.blinds.big,
        committed = {},
        actions = {},
        by_seat = {},
        street_raises = 0,
        preflop_raises = 0,
        limpers = 0,
        aggressor = {},
    }
end

local function on_blind(scan, event)
    scan.pot = scan.pot + event.amount
    if event.kind ~= event_types.BLIND.ANTE then
        scan.committed[event.seat] = (scan.committed[event.seat] or 0) + event.amount
    end
end

local function on_street(scan, event)
    scan.street, scan.bet, scan.street_raises = event.street, 0, 0
    scan.committed = {}
end

-- A bet is measured against the pot once the bettor's call is counted, a call against the pot before the bet.
local function size_fraction(scan, event)
    if event.action == action_kinds.CALL then
        return event.added / math.max(scan.pot - event.added, 1)
    end
    if not AGGRESSIVE[event.action] then
        return 0
    end
    local owed = scan.bet - (scan.committed[event.seat] or 0)
    return (event.to - scan.bet) / math.max(scan.pot + owed, 1)
end

local function record_of(scan, event)
    return {
        seat = event.seat,
        street = scan.street,
        kind = event.action,
        to = event.to,
        added = event.added,
        raises_before = scan.street_raises,
        frac = size_fraction(scan, event),
        all_in = event.all_in,
    }
end

local function note_aggression(scan, event)
    scan.bet = math.max(scan.bet, event.to)
    scan.street_raises = scan.street_raises + 1
    scan.aggressor[scan.street] = event.seat
    if scan.street == state.PREFLOP then
        scan.preflop_raises = scan.preflop_raises + 1
        scan.pf_aggressor = event.seat
    end
end

local function on_acted(scan, event)
    local record = record_of(scan, event)
    scan.actions[#scan.actions + 1] = record
    local seat_actions = scan.by_seat[event.seat] or {}
    seat_actions[#seat_actions + 1] = record
    scan.by_seat[event.seat] = seat_actions
    if AGGRESSIVE[event.action] then
        note_aggression(scan, event)
    elseif event.action == action_kinds.CALL and scan.street == state.PREFLOP and record.raises_before == 0 then
        scan.limpers = scan.limpers + 1
    end
    scan.pot = scan.pot + event.added
    scan.committed[event.seat] = event.to
end

function facts.seated_count(view)
    local count = 0
    for _, entry in ipairs(view.seats) do
        count = count + (entry.status ~= statuses.OUT and 1 or 0)
    end
    return count
end

local HANDLERS = {
    [event_types.BLIND_POSTED] = on_blind,
    [event_types.STREET_DEALT] = on_street,
    [event_types.ACTED] = on_acted,
}

function facts.scan(view)
    local scan = new_scan(view)
    for _, event in ipairs(view.history) do
        local handler = HANDLERS[event.type]
        if handler then
            handler(scan, event)
        end
    end
    return scan
end

return facts
