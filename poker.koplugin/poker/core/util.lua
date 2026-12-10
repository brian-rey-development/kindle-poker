local util = {}

local WEAK_KEYS = { __mode = "k" }

util.CLEAR = {}
util.PER_HUNDRED = 100

function util.copy(map)
    local out = {}
    for key, value in pairs(map) do
        out[key] = value
    end
    return out
end

function util.merge(base, extra)
    local out = util.copy(base)
    for key, value in pairs(extra or {}) do
        out[key] = value
    end
    return out
end

-- Like merge, but a change set to util.CLEAR removes the key.
function util.update(base, changes)
    local out = util.merge(base, changes)
    for key, value in pairs(changes) do
        if value == util.CLEAR then
            out[key] = nil
        end
    end
    return out
end

-- leaf, when given, maps every value that is not a table.
function util.deep_copy(value, leaf)
    if type(value) ~= "table" then
        if leaf then
            return leaf(value)
        end
        return value
    end
    local out = {}
    for key, item in pairs(value) do
        out[key] = util.deep_copy(item, leaf)
    end
    return out
end

function util.sorted_copy(list, less)
    local out = util.copy(list)
    table.sort(out, less)
    return out
end

-- A new list holding the items of every list given, in order.
function util.concat(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, item in ipairs(list) do
            out[#out + 1] = item
        end
    end
    return out
end

function util.set_of(list)
    local out = {}
    for _, item in ipairs(list) do
        out[item] = true
    end
    return out
end

-- Returns a new list with item at the end and, when limit is given, only the newest limit entries.
function util.append_capped(list, item, limit)
    local out = util.copy(list)
    out[#out + 1] = item
    while limit and #out > limit do
        table.remove(out, 1)
    end
    return out
end

local ROUND_HALF = 0.5

function util.round(value)
    return math.floor(value + ROUND_HALF)
end

function util.clamp(value, low, high)
    return math.min(high, math.max(low, value))
end

function util.is_finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

function util.is_whole(value)
    return util.is_finite(value) and value == math.floor(value)
end

-- A finite whole number of at least minimum, which is 0 when left out.
function util.is_count(value, minimum)
    return util.is_whole(value) and value >= (minimum or 0)
end

function util.fail(code, detail)
    return nil, { code = code, detail = detail }
end

local function forget_oldest(store, order, capacity)
    if #order > capacity then
        store[table.remove(order, 1)] = nil
    end
end

local function putter(store, capacity)
    local order = {}
    return function(key, value)
        if capacity and store[key] == nil then
            order[#order + 1] = key
            forget_oldest(store, order, capacity)
        end
        store[key] = value
        return value
    end
end

local function fetcher(store, put)
    return function(key, make, ...)
        local hit = store[key]
        if hit ~= nil then
            return hit
        end
        return put(key, make(...))
    end
end

-- A keyed cache. With a capacity it forgets the oldest key first, and a hit does not renew a key.
-- fetch(key, make, ...) builds a missing value with make(...), while peek never builds one.
function util.memo(capacity, weak_keys)
    local store = setmetatable({}, weak_keys and WEAK_KEYS or nil)
    local put = putter(store, capacity)
    return {
        peek = function(key)
            return store[key]
        end,
        put = put,
        fetch = fetcher(store, put),
    }
end

return util
