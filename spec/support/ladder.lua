local venues = require("poker/career/venues")

local ladder = {}

ladder.HOME = "home_game"
ladder.HOME_BUY_IN = 2500
ladder.RAKED = "westbury_arms"
ladder.CAPPED = "fremont_room"
ladder.TOURNAMENT = "sunday_deepstack"

function ladder.top()
    local all = venues.all()
    return all[#all]
end

return ladder
