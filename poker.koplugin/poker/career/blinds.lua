local util = require("poker/core/util")

local blinds = {}

local HANDS_PER_LEVEL = 6
local FINAL_AVERAGE_BIG_BLINDS = 15
local ANTE_FROM_LEVEL = 5
local ANTE_DIVISOR = 10
local SMALL_BLIND_DIVISOR = 2
local FINAL_LEVEL_HANDS = 0
local MANTISSAS = { 1, 1.5, 2, 3, 4, 5, 6, 8 }
local NICE_BASE = 10

local function next_nice(value)
    local decade = NICE_BASE ^ math.floor(math.log10(value))
    for _, mantissa in ipairs(MANTISSAS) do
        local candidate = util.round(mantissa * decade)
        if candidate > value then
            return candidate
        end
    end
    return decade * NICE_BASE
end

local function level_of(index, big_blind, hands)
    return {
        small_blind = math.floor(big_blind / SMALL_BLIND_DIVISOR),
        big_blind = big_blind,
        ante = index >= ANTE_FROM_LEVEL and math.floor(big_blind / ANTE_DIVISOR) or 0,
        hands = hands,
    }
end

-- The last level is the one where the average stack at the final table is about 15 big blinds, so a
-- table of six cannot stall there.
local function final_big_blind(venue)
    return math.floor(venue.field * venue.starting_stack / venue.seats / FINAL_AVERAGE_BIG_BLINDS)
end

function blinds.ladder(venue)
    local levels, big_blind, target = {}, venue.big_blind, final_big_blind(venue)
    levels[1] = level_of(1, big_blind, HANDS_PER_LEVEL)
    levels[1].small_blind, levels[1].ante = venue.small_blind, 0
    while big_blind < target do
        big_blind = next_nice(big_blind)
        levels[#levels + 1] = level_of(#levels + 1, big_blind, HANDS_PER_LEVEL)
    end
    levels[#levels].hands = FINAL_LEVEL_HANDS
    return levels
end

return blinds
