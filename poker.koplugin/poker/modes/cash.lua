local common = require("poker/modes/common")
local kinds = require("poker/core/engine/kinds")
local util = require("poker/core/util")

local cash = {}

local DEFAULTS = { ante = 0, replace_busted = true }

local function small_blind_fits(small_blind, opts)
    return small_blind <= opts.big_blind
end

local CHECKS = {
    { "seats", common.is_seat_count },
    { "small_blind", common.is_positive },
    { "big_blind", common.is_positive },
    { "starting_stack", common.is_positive },
    { "ante", common.is_non_negative },
    { "replace_busted", common.is_boolean },
    { "rake", common.is_rake },
    { "small_blind", small_blind_fits },
}

function cash.config(opts)
    local o = util.merge(DEFAULTS, opts)
    local mode, err = common.build(kinds.CASH, o, CHECKS)
    if not mode then
        return nil, err
    end
    mode.levels = { { small_blind = o.small_blind, big_blind = o.big_blind, ante = o.ante, hands = 0 } }
    mode.rake = o.rake
    return mode
end

return cash
