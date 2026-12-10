local metrics = require("poker/stats/metrics")

local summary = {}

local WEAK_KEYS = { __mode = "k" }

local function copy(map)
    local out = {}
    for key, value in pairs(map) do
        out[key] = value
    end
    return out
end

-- A saved hand record is never edited. A review is attached by saving a copy, which is a new key.
local function delta_reader(cache)
    return function(record, seat)
        if not seat then
            return nil
        end
        local entry = cache.deltas[record]
        if not entry then
            entry = {}
            cache.deltas[record] = entry
        end
        local delta = entry[seat]
        if delta == nil then
            delta = metrics.delta(record, seat) or false
            entry[seat] = delta
        end
        return delta or nil
    end
end

function summary.new()
    local cache = { deltas = setmetatable({}, WEAK_KEYS), results = {} }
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
    return copy(hit.value)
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
