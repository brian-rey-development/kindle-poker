local venues = require("poker/career/venues")

local ladder = {}

ladder.HOME = "home_game"
ladder.HOME_BUY_IN = 2500
ladder.RAKED = "westbury_arms"
ladder.CAPPED = "fremont_room"
ladder.TOURNAMENT = "sunday_deepstack"

local function of_kind(kind)
    local out = {}
    for _, venue in ipairs(venues.all()) do
        if venue.kind == kind then out[#out + 1] = venue end
    end
    return out
end

function ladder.tournaments()
    return of_kind("tournament")
end

function ladder.cashes()
    return of_kind("cash")
end

function ladder.top()
    local all = venues.all()
    return all[#all]
end

return ladder
