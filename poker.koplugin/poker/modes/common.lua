local seating = require("poker/core/engine/seats")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local common = {}

function common.is_positive(value)
    return util.is_count(value, 1)
end

function common.is_non_negative(value)
    return util.is_count(value, 0)
end

function common.is_seat_count(value)
    return util.is_count(value, seating.MIN_PLAYERS) and value <= state.MAX_SEATS
end

function common.is_rake(value)
    if value == nil then
        return true
    end
    return type(value) == "table"
        and type(value.percent) == "number"
        and value.percent >= 0
        and value.percent <= util.PER_HUNDRED
        and util.is_count(value.cap, 0)
end

-- checks is an ordered list of { field, test } so the first failing field is the one reported.
-- A test gets the field value and the whole option table.
local function validate(opts, checks)
    for _, check in ipairs(checks) do
        local field, test = check[1], check[2]
        if not test(opts[field], opts) then
            return { code = "invalid_option", detail = field }
        end
    end
end

-- The table every mode shares, or the first invalid option. The mode adds its own fields.
function common.build(kind, opts, checks)
    local err = validate(opts, checks)
    if err then
        return nil, err
    end
    return {
        kind = kind,
        seats = opts.seats,
        starting_stack = opts.starting_stack,
    }
end

return common
