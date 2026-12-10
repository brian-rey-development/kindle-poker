local common = require("poker/modes/common")
local util = require("poker/core/util")

local tournament = {}

local DEFAULT_STARTING_STACK = 1500
local DEFAULT_HANDS_PER_LEVEL = 10
local FINAL_LEVEL_HANDS = 0

-- { small_blind, big_blind, ante }. The starting stack is 75 big blinds and antes join at level 5.
local STRUCTURE = {
    { 10, 20, 0 }, { 15, 30, 0 }, { 20, 40, 0 }, { 30, 60, 0 },
    { 40, 80, 10 }, { 50, 100, 10 }, { 75, 150, 15 }, { 100, 200, 25 },
    { 150, 300, 40 }, { 200, 400, 50 }, { 300, 600, 75 }, { 400, 800, 100 },
    { 600, 1200, 150 }, { 800, 1600, 200 }, { 1000, 2000, 250 }, { 1500, 3000, 400 },
    { 2000, 4000, 500 }, { 3000, 6000, 750 }, { 5000, 10000, 1250 },
}

local DEFAULTS = {
    seats = 6,
    starting_stack = DEFAULT_STARTING_STACK,
    hands_per_level = DEFAULT_HANDS_PER_LEVEL,
}

local CHECKS = {
    { "seats", common.is_seat_count },
    { "starting_stack", common.is_positive },
    { "hands_per_level", common.is_positive },
}

local function build_levels(hands_per_level)
    local levels = {}
    for i, row in ipairs(STRUCTURE) do
        levels[i] = {
            small_blind = row[1],
            big_blind = row[2],
            ante = row[3],
            hands = i == #STRUCTURE and FINAL_LEVEL_HANDS or hands_per_level,
        }
    end
    return levels
end

function tournament.config(opts)
    local o = util.merge(DEFAULTS, opts)
    local err = common.validate(o, CHECKS)
    if err then
        return nil, err
    end
    return {
        kind = "tournament",
        seats = o.seats,
        starting_stack = o.starting_stack,
        levels = build_levels(o.hands_per_level),
        rebuy = false,
        replace_busted = false,
    }
end

return tournament
