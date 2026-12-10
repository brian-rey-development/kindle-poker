local common = require("poker/modes/common")
local util = require("poker/core/util")

local cash = {}

local STARTING_BIG_BLINDS = 100
local DEFAULTS = {
    seats = 6,
    small_blind = 25,
    big_blind = 50,
    ante = 0,
    rebuy = true,
    replace_busted = true,
}

local CHECKS = {
    { "seats", common.is_seat_count },
    { "small_blind", common.is_positive },
    { "big_blind", common.is_positive },
    { "starting_stack", common.is_positive },
    { "ante", common.is_non_negative },
    { "rebuy", common.is_boolean },
    { "replace_busted", common.is_boolean },
    { "rake", common.is_rake },
}

function cash.config(opts)
    local o = util.merge(DEFAULTS, opts)
    o.starting_stack = o.starting_stack or STARTING_BIG_BLINDS * (tonumber(o.big_blind) or 0)
    local err = common.validate(o, CHECKS)
    if err then
        return nil, err
    end
    if o.small_blind > o.big_blind then
        return nil, { code = "invalid_option", detail = "small_blind" }
    end
    return {
        kind = "cash",
        seats = o.seats,
        starting_stack = o.starting_stack,
        levels = { { small_blind = o.small_blind, big_blind = o.big_blind, ante = o.ante, hands = 0 } },
        rebuy = o.rebuy,
        replace_busted = o.replace_busted,
        rake = o.rake,
    }
end

return cash
