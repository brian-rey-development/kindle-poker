local util = require("poker/core/util")

local regulars = {}

local function sorted(list, less)
    local out = util.copy(list)
    table.sort(out, less)
    return out
end

local function unlock_ranks(venues)
    local ranks, names = {}, {}
    for index, venue in ipairs(sorted(venues, function(a, b) return a.unlock_bankroll < b.unlock_bankroll end)) do
        ranks[venue.id], names[venue.id] = index, venue.name
    end
    return ranks, names
end

local function first_rank(character, ranks)
    local best = math.huge
    for _, id in ipairs(character.venues) do best = math.min(best, ranks[id] or math.huge) end
    return best
end

local function ordering(met, ranks)
    return function(a, b)
        local a_met, b_met = met[a.id], met[b.id]
        if (a_met ~= nil) ~= (b_met ~= nil) then return a_met ~= nil end
        if a_met and a_met.hands ~= b_met.hands then return a_met.hands > b_met.hands end
        local a_rank, b_rank = first_rank(a, ranks), first_rank(b, ranks)
        if a_rank ~= b_rank then return a_rank < b_rank end
        return a.id < b.id
    end
end

-- The characters of a library, ranked for a player. Met ones come first, the most played first, and the
-- rest by the cheapest venue where they sit. book.places answers the venue names of a character in the
-- same order.
function regulars.book(venues)
    local ranks, names = unlock_ranks(venues)
    return {
        order = function(characters, met) return sorted(characters, ordering(met, ranks)) end,
        places = function(character)
            local ids = sorted(character.venues, function(a, b)
                return (ranks[a] or math.huge) < (ranks[b] or math.huge)
            end)
            local out = {}
            for index, id in ipairs(ids) do out[index] = names[id] or id end
            return out
        end,
    }
end

return regulars
