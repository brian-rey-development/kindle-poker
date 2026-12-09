local replay = require("poker/core/engine/replay")
local facts = require("poker/stats/facts")

local history = {}

local VERSION = 1
local CAPACITY = 500
local HUMAN_SEAT = 1

function history.new()
    return { version = VERSION, records = {} }
end

function history.count(store)
    return store and #store.records or 0
end

function history.append(store, record)
    local records = {}
    local old = store and store.records or {}
    local first = math.max(1, #old - CAPACITY + 2)
    for i = first, #old do
        records[#records + 1] = old[i]
    end
    records[#records + 1] = record
    return { version = VERSION, records = records }
end

local function verdict_counts(review)
    local counts = { good = 0, questionable = 0, mistake = 0 }
    for _, decision in ipairs(review or {}) do
        counts[decision.verdict] = counts[decision.verdict] + 1
    end
    return counts
end

local function summarize(record)
    local f = facts.summarize(record.events, HUMAN_SEAT)
    return {
        hand_number = record.hand_number,
        mode = record.mode,
        hole = f.hole,
        net = f.net,
        big_blind = f.big_blind,
        pot = f.pot,
        folded = f.folded,
        showdown = f.showdown,
        street = f.street,
        reviewed = record.review ~= nil,
        verdicts = verdict_counts(record.review),
    }
end

-- Newest first. offset is the number of hands to skip, so history.list(store, 0, 20) is the first page.
function history.list(store, offset, limit)
    local records, out = store and store.records or {}, {}
    local newest = #records - (offset or 0)
    local oldest = math.max(1, newest - (limit or #records) + 1)
    for i = newest, oldest, -1 do
        out[#out + 1] = summarize(records[i])
    end
    return out
end

function history.at(store, offset)
    local records = store and store.records or {}
    return records[#records - (offset or 0)]
end

-- Yields (HandState, Event) for every event of the hand. The state is the one the event belongs to,
-- which is the state after the action that produced it. Returns nil, err when the log does not replay.
function history.replay(record)
    local frames, err = replay.frames(record.events)
    if not frames then
        return nil, err
    end
    local frame_index, event_index = 1, 0
    return function()
        event_index = event_index + 1
        while frames[frame_index] and event_index > #frames[frame_index].events do
            frame_index, event_index = frame_index + 1, 1
        end
        local frame = frames[frame_index]
        if frame then
            return frame.after, frame.events[event_index]
        end
    end
end

return history
