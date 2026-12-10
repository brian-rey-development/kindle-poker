local util = {}

local WEAK_KEYS = { __mode = "k" }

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

function util.deep_copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for key, item in pairs(value) do
        out[key] = util.deep_copy(item)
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

function util.round(value)
    return math.floor(value + 0.5)
end

function util.clamp(value, low, high)
    return math.min(high, math.max(low, value))
end

function util.fail(code, detail)
    return nil, { code = code, detail = detail }
end

-- A keyed cache. With a capacity it forgets the oldest key first, and a hit does not renew a key.
-- fetch(key, make, ...) builds a missing value with make(...), while peek never builds one.
function util.memo(capacity, weak_keys)
    local store = setmetatable({}, weak_keys and WEAK_KEYS or nil)
    local order, cache = {}, {}
    function cache.peek(key)
        return store[key]
    end
    function cache.put(key, value)
        if capacity and store[key] == nil then
            order[#order + 1] = key
            if #order > capacity then
                store[table.remove(order, 1)] = nil
            end
        end
        store[key] = value
        return value
    end
    function cache.fetch(key, make, ...)
        local hit = store[key]
        if hit ~= nil then
            return hit
        end
        return cache.put(key, make(...))
    end
    return cache
end

return util
