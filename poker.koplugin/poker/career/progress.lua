local access = require("poker/career/access")
local invitations = require("poker/career/invitations")
local news = require("poker/career/news")
local stages = require("poker/career/stages")
local state = require("poker/career/state")
local venues = require("poker/career/venues")
local util = require("poker/core/util")

local progress = {}

local function unlock_reached(current)
    local unlocked, events, worth = {}, {}, state.worth(current)
    for id, open in pairs(current.unlocked_venues) do
        unlocked[id] = open
    end
    for _, venue in ipairs(venues.all()) do
        if not unlocked[venue.id] and access.is_open(current, venue, worth) then
            unlocked[venue.id] = true
            events[#events + 1] = { type = "venue_unlocked", venue_id = venue.id }
        end
    end
    return util.merge(current, { unlocked_venues = unlocked }), events
end

local function join(first, second)
    local out = {}
    for _, list in ipairs({ first, second }) do
        for _, event in ipairs(list) do
            out[#out + 1] = event
        end
    end
    return out
end

local function stage_events(before, after)
    local was, now = stages.of(before.peak_bankroll), stages.of(after.peak_bankroll)
    if was == now then
        return {}
    end
    return { { type = "stage_up", stage = now } }
end

-- Everything that follows from money, reputation and hands changing: the peak, invitations, the venues
-- that open and the stage. Venues never lock again, so this only ever adds.
function progress.refresh(current)
    local raised = state.raise_peak(current)
    local issued, invited = invitations.check(raised)
    local unlocked, opened = unlock_reached(util.merge(raised, { invitations = issued }))
    local events = join(join(invited, opened), stage_events(current, unlocked))
    return news.push(unlocked, events), events
end

return progress
