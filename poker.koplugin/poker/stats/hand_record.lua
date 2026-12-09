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

-- id is unique inside a career, hand_number only inside a table.
function hand_record.build(id, hand, mode_kind, roster)
    return {
        version = VERSION,
        id = id,
        hand_number = hand.hand_number,
        mode = mode_kind,
        roster = copy_value(roster),
        events = plain_events(hand.log),
    }
end

-- A review that cannot be computed leaves the record as it was. Numbers that a file cannot hold become zero.
function hand_record.with_review(record, review)
    local out = {}
    for key, value in pairs(record) do
        out[key] = value
    end
    out.review = review and copy_value(review) or nil
    return out
end

return hand_record
