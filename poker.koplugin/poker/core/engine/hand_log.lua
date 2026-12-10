local hand_log = {}

-- The seats that won a share of any pot in a hand log, as a set.
function hand_log.winners(events)
    local winners = {}
    for _, event in ipairs(events) do
        if event.type == "pot_awarded" then
            for _, seat in ipairs(event.winners) do
                winners[seat] = true
            end
        end
    end
    return winners
end

return hand_log
