local event_types = require("poker/core/engine/event_types")

local hand_log = {}

-- The seats that won a share of any pot in a hand log, as a set.
function hand_log.winners(log)
    local winners = {}
    for _, event in ipairs(log) do
        if event.type == event_types.POT_AWARDED then
            for _, seat in ipairs(event.winners) do
                winners[seat] = true
            end
        end
    end
    return winners
end

return hand_log
