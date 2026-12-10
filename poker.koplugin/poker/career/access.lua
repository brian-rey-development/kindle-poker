local access = {}

local BANKROLL, REPUTATION, INVITATION = "bankroll", "reputation", "invitation"

local function required_reputation(venue)
    return venue.reputation or 0
end

-- What still keeps a venue shut, in the order the player has to meet it. Empty means open.
function access.blockers(current, venue, worth)
    local out = {}
    if worth < venue.unlock_bankroll then
        out[#out + 1] = { kind = BANKROLL, need = venue.unlock_bankroll, have = worth }
    end
    if current.reputation < required_reputation(venue) then
        out[#out + 1] = { kind = REPUTATION, need = required_reputation(venue), have = current.reputation }
    end
    if venue.invitation and not current.invitations[venue.id] then
        out[#out + 1] = { kind = INVITATION }
    end
    return out
end

function access.is_open(current, venue, worth)
    return #access.blockers(current, venue, worth) == 0
end

return access
