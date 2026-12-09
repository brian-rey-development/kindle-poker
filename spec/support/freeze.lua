local freeze = {}

function freeze.deep_copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in pairs(value) do
        out[k] = freeze.deep_copy(v)
    end
    return out
end

local function equal(a, b, path)
    if type(a) ~= type(b) then
        return false, path
    end
    if type(a) ~= "table" then
        return a == b, path
    end
    for k, v in pairs(a) do
        local ok, where = equal(v, b[k], path .. "." .. tostring(k))
        if not ok then
            return false, where
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false, path .. "." .. tostring(k)
        end
    end
    return true
end

function freeze.deep_equal(a, b)
    return equal(a, b, "")
end

-- Runs fn and fails if it changed any field of value, so a reducer cannot mutate its input.
function freeze.assert_unchanged(value, fn)
    local before = freeze.deep_copy(value)
    local result = { fn() }
    local ok, where = equal(before, value, "")
    assert(ok, "input was mutated at " .. tostring(where))
    return unpack(result)
end

return freeze
