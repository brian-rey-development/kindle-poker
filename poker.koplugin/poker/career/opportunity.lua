local calendar = require("poker/career/calendar")
local kinds = require("poker/core/engine/kinds")
local ladder = require("poker/career/ladder")
local news = require("poker/career/news")
local staking = require("poker/career/staking")

local opportunity = {}

local SAFE_BUY_INS = 5
local TOURNAMENT_SHARE = 5

local function can_enter(career, venue)
    if staking.covers(career, venue) then return true end
    return career.bankroll >= venue.buy_in.min * TOURNAMENT_SHARE
end

local function better_tournament(career, candidate, best)
    if not best then return true end
    if staking.covers(career, candidate) ~= staking.covers(career, best) then
        return staking.covers(career, candidate)
    end
    return candidate.buy_in.min > best.buy_in.min
end

local function better_table(career, candidate, best)
    if not best then return true end
    local safe = career.bankroll >= candidate.buy_in.max * SAFE_BUY_INS
    local best_safe = career.bankroll >= best.buy_in.max * SAFE_BUY_INS
    if safe ~= best_safe then return safe end
    return candidate.big_blind > best.big_blind
end

local function pick(venues, is_playable, is_better)
    local best
    for _, venue in ipairs(venues) do
        if is_playable(venue) and is_better(venue, best) then best = venue end
    end
    return best
end

function opportunity.todays_tournament(career, venues)
    return pick(venues, function(venue)
        return kinds.is_tournament(venue) and ladder.is_unlocked(career, venue)
            and calendar.is_open(venue, career.day) and can_enter(career, venue)
    end, function(venue, best) return better_tournament(career, venue, best) end)
end

function opportunity.best_table(career, venues)
    return pick(venues, function(venue)
        return not kinds.is_tournament(venue) and ladder.is_unlocked(career, venue)
            and career.bankroll >= venue.buy_in.min
    end, function(venue, best) return better_table(career, venue, best) end)
end

local function find(venues, id)
    for _, venue in ipairs(venues) do
        if venue.id == id then return venue end
    end
    return nil
end

-- The newest invitation to a venue the player can already enter, with the event that carries the host.
function opportunity.invitation(career, venues)
    for _, event in ipairs(news.recent(career)) do
        local venue = event.type == "invited" and find(venues, event.venue_id)
        if venue and ladder.is_unlocked(career, venue) and career.bankroll >= venue.buy_in.min then
            return event, venue
        end
    end
    return nil, nil
end

return opportunity
