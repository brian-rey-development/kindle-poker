-- A fixed blind ladder for specs of the engine. The career builds the real one in career/blinds.
local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")
local util = require("poker/core/util")

local structure = {}

local DEFAULT_SEATS = 6
local DEFAULT_STARTING_STACK = 1500
local DEFAULT_HANDS_PER_LEVEL = 10
local DEFAULT_SMALL_BLIND, DEFAULT_BIG_BLIND = 25, 50
local FINAL_LEVEL_HANDS = 0

-- { small_blind, big_blind, ante }.
local STEPS = {
    { 10, 20, 0 }, { 15, 30, 0 }, { 20, 40, 0 }, { 30, 60, 0 },
    { 40, 80, 10 }, { 50, 100, 10 }, { 75, 150, 15 }, { 100, 200, 25 },
    { 150, 300, 40 }, { 200, 400, 50 }, { 300, 600, 75 }, { 400, 800, 100 },
    { 600, 1200, 150 }, { 800, 1600, 200 }, { 1000, 2000, 250 }, { 1500, 3000, 400 },
    { 2000, 4000, 500 }, { 3000, 6000, 750 }, { 5000, 10000, 1250 },
}

function structure.levels(hands_per_level)
    local levels = {}
    for index, step in ipairs(STEPS) do
        levels[index] = {
            small_blind = step[1], big_blind = step[2], ante = step[3],
            hands = index == #STEPS and FINAL_LEVEL_HANDS or hands_per_level,
        }
    end
    return levels
end

-- Takes the cash options and fills in the blinds that the career would pass from the venue.
function structure.cash(opts)
    local base = { seats = DEFAULT_SEATS, small_blind = DEFAULT_SMALL_BLIND, big_blind = DEFAULT_BIG_BLIND }
    return cash.config(util.merge(base, opts))
end

-- Takes the tournament options and also hands_per_level, and fills in what the career would pass.
function structure.tournament(opts)
    local given = opts or {}
    local base = { seats = DEFAULT_SEATS, starting_stack = DEFAULT_STARTING_STACK, replace_busted = false }
    base.levels = structure.levels(given.hands_per_level or DEFAULT_HANDS_PER_LEVEL)
    local merged = util.merge(base, given)
    merged.hands_per_level = nil
    return tournament.config(merged)
end

return structure
