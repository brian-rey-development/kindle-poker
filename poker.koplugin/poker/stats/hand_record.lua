local hand_record = {}

local VERSION = 1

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

-- id is unique inside a career, hand_number only inside a table.
function hand_record.build(id, hand, mode_kind, roster)
    return {
        version = VERSION,
        id = id,
        hand_number = hand.hand_number,
        mode = mode_kind,
        roster = public_roster(roster),
        events = plain_events(hand.log),
    }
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
    local out = {}
    for key, value in pairs(record) do
        out[key] = value
    end
    if review then
        out.review = {}
        for index, decision in ipairs(review) do
            out.review[index] = kept_review(decision)
        end
    end
    return out
end

return hand_record
