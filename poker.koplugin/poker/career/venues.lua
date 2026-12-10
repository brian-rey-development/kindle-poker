local data = require("poker/career/data/venues")

local venues = {}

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
    return venue.field * (venue.buy_in.min - venue.fee)
end

return venues
