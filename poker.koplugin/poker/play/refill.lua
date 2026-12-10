local event_types = require("poker/core/engine/event_types")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local tables = require("poker/career/tables")

local refill = {}

-- Fills each seat that the events opened, one by one, as long as the session goes on.
function refill.open_seats(current, events, fill_seat)
    for _, event in ipairs(events) do
        if event.type == event_types.SEAT_OPENED and not current.over then
            current = fill_seat(current, event.seat)
        end
    end
    return current
end

-- A cash table seats a new regular with the starting stack whenever a bot busts.
function refill.cash(args)
    return refill.open_seats(args.session, args.events, function(current, seat)
        local generator = rng.derive(args.seed + args.hand_number, "seat" .. seat)
        local info, stack = tables.replace_busted(args.career, current, args.venue.id, generator)
        if not info then
            return current
        end
        return (session.seat(current, info, stack))
    end)
end

return refill
