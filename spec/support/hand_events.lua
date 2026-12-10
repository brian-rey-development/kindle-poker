-- Hand-log events that the stats specs build by hand.
local hand_events = {}

function hand_events.acted(seat, action, to)
    return { type = "acted", seat = seat, action = action, to = to or 0, added = 0, stack_after = 0 }
end

return hand_events
