local data = require("poker/career/data/venues")

local venues = {}

local PRIZE_ROUNDING = 0.5

function venues.all()
    return data
end

function venues.get(id)
    for _, venue in ipairs(data) do
        if venue.id == id then
            return venue
        end
    end
end

-- Every entrant pays the buy-in, the house keeps the fee and the rest is shared out by place.
function venues.prize_pool(venue)
    return venue.seats * (venue.buy_in.min - venue.fee)
end

function venues.payout(venue, placement)
    local share = venue.prizes and placement and venue.prizes[placement]
    if not share then
        return 0
    end
    return math.floor(venues.prize_pool(venue) * share + PRIZE_ROUNDING)
end

return venues
