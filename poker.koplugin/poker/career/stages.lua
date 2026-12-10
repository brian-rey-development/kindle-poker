local venues = require("poker/career/venues")

local stages = {}

local IDS = { "recreational", "local_regular", "professional", "international", "high_stakes", "elite" }

stages.ids = IDS

local floors

local function lowest_unlock_by_stage()
    local lowest = {}
    for _, venue in ipairs(venues.all()) do
        local known = lowest[venue.stage]
        if not known or venue.unlock_bankroll < known then
            lowest[venue.stage] = venue.unlock_bankroll
        end
    end
    return lowest
end

function stages.floor(stage_id)
    floors = floors or lowest_unlock_by_stage()
    return floors[stage_id]
end

function stages.index_of(stage_id)
    for index, id in ipairs(IDS) do
        if id == stage_id then
            return index
        end
    end
end

function stages.of(bankroll)
    local reached = 1
    for index, id in ipairs(IDS) do
        if bankroll >= stages.floor(id) then
            reached = index
        end
    end
    return IDS[reached], reached
end

function stages.next(bankroll)
    local _, index = stages.of(bankroll)
    local id = IDS[index + 1]
    if not id then
        return nil
    end
    return { id = id, floor = stages.floor(id) }
end

return stages
