local library = require("poker/ai/library")
local venues = require("poker/career/venues")

local invitations = {}

local MIN_HANDS_TOGETHER = 150

local function plays_at(character, venue_id)
    for _, id in ipairs(character.venues) do
        if id == venue_id then
            return true
        end
    end
    return false
end

local function better_host(candidate, best)
    if not best then
        return true
    end
    if candidate.hands ~= best.hands then
        return candidate.hands > best.hands
    end
    return candidate.character_id < best.character_id
end

-- The regular who played the most hands with the player and sits at the venue, once they played enough.
local function host_for(current, venue)
    local best
    for id, record in pairs(current.met) do
        local character = library.get(id)
        local candidate = { character_id = id, hands = record.hands }
        if character and record.hands >= MIN_HANDS_TOGETHER and plays_at(character, venue.id)
            and better_host(candidate, best) then
            best = candidate
        end
    end
    return best
end

local function copy_map(map)
    local out = {}
    for key, value in pairs(map) do
        out[key] = value
    end
    return out
end

function invitations.check(current)
    local issued, events = copy_map(current.invitations), {}
    for _, venue in ipairs(venues.all()) do
        local host = venue.invitation and not issued[venue.id] and current.reputation >= (venue.reputation or 0)
            and host_for(current, venue)
        if host then
            issued[venue.id] = host.character_id
            events[#events + 1] = { type = "invited", venue_id = venue.id, character_id = host.character_id }
        end
    end
    return issued, events
end

return invitations
