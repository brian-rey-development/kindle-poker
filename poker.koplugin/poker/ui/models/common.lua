local format = require("poker/ui/format")
local util = require("poker/core/util")

local common = {}

local LADDER_STEP_BLINDS = 10
local DEFAULT_STACK_BLINDS = 100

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

function common.net_text(t, net, fmt)
    if net == 0 then return t("ui.result.even") end
    return t(net > 0 and "ui.result.won" or "ui.result.lost", { amount = fmt(math.abs(net)) })
end

function common.net_value(t, net, even_key)
    if net == 0 then return t(even_key) end
    return format.signed_money(net)
end

function common.append(list, ...)
    for _, extra in ipairs({ ... }) do
        for _, item in ipairs(extra) do list[#list + 1] = item end
    end
    return list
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
    local out = util.copy(list)
    table.sort(out, less)
    return out
end

function common.count(t, key, amount)
    return t(key .. (amount == 1 and ".one" or ".other"), { n = format.chips(amount) })
end

return common
