local metrics = require("poker/stats/metrics")
local util = require("poker/core/util")

local summary = {}

local function delta_or_false(record, seat)
    return metrics.delta(record, seat) or false
end

-- A saved hand record is never edited. A review is attached by saving a copy, which is a new key.
local function delta_reader(cache)
    return function(record, seat)
        if not seat then
            return nil
        end
        local by_seat = cache.deltas.fetch(record, util.memo)
        return by_seat.fetch(seat, delta_or_false, record, seat) or nil
    end
end

function summary.new()
    local cache = { deltas = util.memo(nil, true), results = {} }
    cache.read = delta_reader(cache)
    return cache
end

local shared = summary.new()

local function stamp_of(records)
    return { count = #records, first = records[1], last = records[#records] }
end

local function same_stamp(a, b)
    return a.count == b.count and a.first == b.first and a.last == b.last
end

local function cached(cache, name, records, build)
    local stamp = stamp_of(records)
    local hit = cache.results[name]
    if not (hit and same_stamp(hit.stamp, stamp)) then
        hit = { stamp = stamp, value = build() }
        cache.results[name] = hit
    end
    return util.copy(hit.value)
end

-- Same result as metrics.compute. It is recomputed only when the history grows, shrinks or turns over.
function summary.compute(records, seat, cache)
    local use = cache or shared
    return cached(use, "seat:" .. tostring(seat), records, function()
        return metrics.compute(records, seat, use.read)
    end)
end

-- Same result as metrics.observed, kept apart for each character.
function summary.observed(records, character_id, cache)
    local use = cache or shared
    return cached(use, "character:" .. tostring(character_id), records, function()
        return metrics.observed(records, character_id, use.read)
    end)
end

return summary
