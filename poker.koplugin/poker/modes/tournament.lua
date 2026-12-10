local common = require("poker/modes/common")
local kinds = require("poker/core/engine/kinds")

local tournament = {}

local function is_level(level)
    return type(level) == "table" and common.is_positive(level.small_blind) and common.is_positive(level.big_blind)
        and common.is_non_negative(level.ante) and common.is_non_negative(level.hands)
end

-- A level with no hand limit ends the list, because the blinds stop rising there.
local function is_ladder(levels)
    if type(levels) ~= "table" or #levels == 0 or levels[#levels].hands ~= 0 then
        return false
    end
    for _, level in ipairs(levels) do
        if not is_level(level) then
            return false
        end
    end
    return true
end

local CHECKS = {
    { "seats", common.is_seat_count },
    { "starting_stack", common.is_positive },
    { "levels", is_ladder },
    { "replace_busted", common.is_boolean },
}

-- The blind ladder comes from the caller, because the career owns the blind rules.
function tournament.config(opts)
    local mode, err = common.build(kinds.TOURNAMENT, opts, CHECKS)
    if not mode then
        return nil, err
    end
    mode.levels = opts.levels
    return mode
end

return tournament
