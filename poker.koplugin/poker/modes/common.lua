local common = {}

local MIN_SEATS = 2
local MAX_SEATS = 6
local MAX_PERCENT = 100

function common.merge(defaults, opts)
    local merged = {}
    for k, v in pairs(defaults) do
        merged[k] = v
    end
    for k, v in pairs(opts or {}) do
        merged[k] = v
    end
    return merged
end

function common.is_count(value, minimum)
    return type(value) == "number" and value == math.floor(value) and value >= minimum
        and value < math.huge
end

function common.is_positive(value)
    return common.is_count(value, 1)
end

function common.is_non_negative(value)
    return common.is_count(value, 0)
end

function common.is_seat_count(value)
    return common.is_count(value, MIN_SEATS) and value <= MAX_SEATS
end

function common.is_boolean(value)
    return type(value) == "boolean"
end

function common.is_rake(value)
    if value == nil then
        return true
    end
    return type(value) == "table"
        and type(value.percent) == "number"
        and value.percent >= 0
        and value.percent <= MAX_PERCENT
        and common.is_count(value.cap, 0)
end

-- checks is an ordered list of { field, test } so the first failing field is the one reported.
function common.validate(opts, checks)
    for _, check in ipairs(checks) do
        local field, test = check[1], check[2]
        if not test(opts[field]) then
            return { code = "invalid_option", detail = field }
        end
    end
end

return common
