local kinds = require("poker/core/engine/kinds")
local payouts = require("poker/career/payouts")
local stages = require("poker/career/stages")

local reputation = {}

local WIN_PER_PRESTIGE = 10
local FINAL_TABLE_PER_PRESTIGE = 4
local CASH_PER_PRESTIGE = 2
local SESSION_WIN_PER_PRESTIGE = 1
local MIN_SESSION_HANDS = 10
local BIG_POT_BIG_BLINDS = 50
local BIG_POT_POINTS = 1
local FIRST_PLACE = 1

local function prestige(venue)
    return stages.index_of(venue.stage)
end

function reputation.for_tournament(venue, placement)
    if not placement or placement > payouts.places(venue) then
        return 0
    end
    if placement == FIRST_PLACE then
        return WIN_PER_PRESTIGE * prestige(venue)
    end
    if placement <= venue.seats then
        return FINAL_TABLE_PER_PRESTIGE * prestige(venue)
    end
    return CASH_PER_PRESTIGE * prestige(venue)
end

function reputation.for_session(venue, bought_in, chips, hands)
    local won = venue.kind == kinds.CASH and chips > bought_in and hands >= MIN_SESSION_HANDS
    return won and SESSION_WIN_PER_PRESTIGE * prestige(venue) or 0
end

function reputation.for_pot(hero)
    local big = hero.net > 0 and hero.net >= BIG_POT_BIG_BLINDS * hero.big_blind
    return big and BIG_POT_POINTS or 0
end

return reputation
