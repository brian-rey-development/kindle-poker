local data = require("poker/career/data/venues")
local overlay = require("poker/core/overlay")

local venues = {}

local LOCALIZED = {
    es = overlay.apply_all(data, require("poker/career/data/venues_es")),
    en = overlay.apply_all(data, require("poker/career/data/venues_en")),
}

function venues.all(lang)
    return overlay.pick(LOCALIZED, lang)
end

function venues.get(id, lang)
    for _, venue in ipairs(venues.all(lang)) do
        if venue.id == id then return venue end
    end
end

-- Every entrant pays the buy-in, the house keeps the fee and the rest is shared out by place.
function venues.prize_pool(venue)
    return venue.field * (venue.buy_in.min - venue.fee)
end

return venues
