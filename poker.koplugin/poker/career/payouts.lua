local util = require("poker/core/util")
local venues = require("poker/career/venues")

local payouts = {}

local MIN_CASH_MULTIPLE = 1.2
local CURVE_EXPONENT = 1.2
local FIRST_PLACE = 1

payouts.FIRST_PLACE = FIRST_PLACE

local built = util.memo(nil, true)

function payouts.places(venue)
    return math.floor(venue.field * venue.paid_fraction)
end

local function curve_weights(places)
    local weights, total = {}, 0
    for place = FIRST_PLACE, places do
        weights[place] = place ^ -CURVE_EXPONENT
        total = total + weights[place]
    end
    return weights, total
end

-- Every paid place gets the minimum cash and the rest of the pool follows a power curve. Rounding
-- leftovers go to first place so the prizes add up to the pool exactly.
local function build(venue)
    local places, pool = payouts.places(venue), venues.prize_pool(venue)
    local minimum = math.floor(venue.buy_in.min * MIN_CASH_MULTIPLE)
    local excess = pool - places * minimum
    local weights, total = curve_weights(places)
    local prizes, paid = {}, 0
    for place = FIRST_PLACE, places do
        prizes[place] = minimum + math.floor(excess * weights[place] / total)
        paid = paid + prizes[place]
    end
    prizes[FIRST_PLACE] = prizes[FIRST_PLACE] + pool - paid
    return prizes
end

function payouts.schedule(venue)
    return built.fetch(venue, build, venue)
end

function payouts.prize(venue, placement)
    return placement and payouts.schedule(venue)[placement] or 0
end

return payouts
