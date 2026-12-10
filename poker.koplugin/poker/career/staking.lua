local kinds = require("poker/core/engine/kinds")
local state = require("poker/career/state")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local staking = {}

local MIN_REPUTATION = 20
local MIN_HANDS_TOGETHER = 30
local COOLDOWN_DAYS = 14
local BACKER_SHARE = 0.5
local OFFERED, ACTIVE = "offered", "active"

staking.BACKER_SHARE = BACKER_SHARE
staking.MIN_REPUTATION = MIN_REPUTATION
staking.MIN_HANDS_TOGETHER = MIN_HANDS_TOGETHER
staking.COOLDOWN_DAYS = COOLDOWN_DAYS

local function cheapest_tournament(current)
    local cheapest
    for _, venue in ipairs(venues.all()) do
        local playable = venue.kind == kinds.TOURNAMENT and current.reputation >= (venue.reputation or 0)
        if playable and (not cheapest or venue.buy_in.min < cheapest.buy_in.min) then
            cheapest = venue
        end
    end
    return cheapest
end

local function closest_backer(current)
    local best, best_hands
    for id, record in pairs(current.met) do
        local better = record.hands > (best_hands or 0) or (record.hands == best_hands and id < best)
        if record.hands >= MIN_HANDS_TOGETHER and better then
            best, best_hands = id, record.hands
        end
    end
    return best
end

local function cooled_down(current)
    return current.last_stake_day == nil or current.day - current.last_stake_day >= COOLDOWN_DAYS
end

-- Someone who knows the player pays a tournament entry once, and only for a player with a name who
-- would otherwise be out of the game. The player cannot be offered another one for two weeks.
function staking.offer(current)
    if current.stake or current.reputation < MIN_REPUTATION or not cooled_down(current) then
        return nil
    end
    local venue, backer = cheapest_tournament(current), closest_backer(current)
    if not (venue and backer) then
        return nil
    end
    return { phase = OFFERED, backer = backer, venue_id = venue.id, entry = venue.buy_in.min }
end

function staking.is_offered(current)
    return current.stake ~= nil and current.stake.phase == OFFERED
end

function staking.accept(current)
    if not staking.is_offered(current) then
        return current
    end
    return util.merge(current, { stake = util.merge(current.stake, { phase = ACTIVE }) })
end

function staking.clear(current)
    return util.merge(state.without(current, "stake"), { last_stake_day = current.day })
end

function staking.covers(current, venue)
    return current.stake ~= nil and current.stake.phase == ACTIVE and current.stake.venue_id == venue.id
end

function staking.split(prize)
    local backer = math.floor(prize * BACKER_SHARE)
    return prize - backer, backer
end

return staking
