local data = require("poker/career/data/venues")
local overlay = require("poker/core/overlay")

local venues = {}

local TRANSLATIONS = { en = overlay.optional("poker/career/data/venues_en") }

-- lang picks the text a screen shows. A language with no translation file gets the base data.
function venues.all(lang)
    return overlay.apply_all(data, TRANSLATIONS[lang])
end

function venues.get(id, lang)
    for _, venue in ipairs(data) do
        if venue.id == id then
            return overlay.apply(venue, TRANSLATIONS[lang])
        end
    end
end

-- Every entrant pays the buy-in, the house keeps the fee and the rest is shared out by place.
function venues.prize_pool(venue)
    return venue.field * (venue.buy_in.min - venue.fee)
end

return venues
