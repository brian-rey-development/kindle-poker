local format = require("poker/ui/format")

local common = {}

local LADDER_STEP_BLINDS = 10
local DEFAULT_STACK_BLINDS = 100
local NO_VALUE = "-"

function common.players(value)
    return format.chips(value)
end

function common.ordinal(n)
    return { ord = n }
end

function common.money(cents)
    return format.money(cents)
end

function common.signed_money(cents)
    if cents > 0 then return "+" .. format.money(cents) end
    return format.money(cents)
end

function common.stakes(venue)
    return format.blinds(venue.small_blind, venue.big_blind, true)
end

function common.is_tournament(venue)
    return venue.kind == "tournament"
end

function common.go(to, args)
    return { to = to, args = args }
end

function common.optional_text(t, key, params)
    if not key then return nil end
    local text = t(key, params)
    return text ~= key and text or nil
end

function common.decimal(value, digits)
    if value == nil then return NO_VALUE end
    return format.decimal(value, digits)
end

function common.percent(ratio)
    if ratio == nil then return NO_VALUE end
    return format.percent(ratio)
end

function common.buy_in_step(venue)
    return math.max(venue.big_blind * LADDER_STEP_BLINDS, 1)
end

function common.default_buy_in(venue, low, high)
    local wanted = venue.big_blind * DEFAULT_STACK_BLINDS
    return math.max(low, math.min(high, wanted))
end

function common.index_by(list, key)
    local out = {}
    for _, item in ipairs(list) do out[item[key]] = item end
    return out
end

function common.sorted_copy(list, less)
    local out = {}
    for index, item in ipairs(list) do out[index] = item end
    table.sort(out, less)
    return out
end

function common.count(t, key, amount)
    return t(key .. (amount == 1 and ".one" or ".other"), { n = format.chips(amount) })
end

return common
