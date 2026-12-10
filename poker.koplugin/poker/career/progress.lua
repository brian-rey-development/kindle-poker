local access = require("poker/career/access")
local invitations = require("poker/career/invitations")
local news = require("poker/career/news")
local state = require("poker/career/state")
local venues = require("poker/career/venues")
local util = require("poker/core/util")

local progress = {}

local function unlock_reached(current)
    local unlocked, worth = util.copy(current.unlocked_venues), state.worth(current)
    for _, venue in ipairs(venues.all()) do
        if not unlocked[venue.id] and access.is_open(current, venue, worth) then
            unlocked[venue.id] = true
        end
    end
    return util.merge(current, { unlocked_venues = unlocked })
end

-- Everything that follows from money, reputation and hands changing: the peak, invitations and the venues
-- that open. Venues never lock again, so this only ever adds.
function progress.refresh(current)
    local raised = state.raise_peak(current)
    local issued, invited = invitations.check(raised)
    local unlocked = unlock_reached(util.merge(raised, { invitations = issued }))
    return news.push(unlocked, invited), invited
end

return progress
