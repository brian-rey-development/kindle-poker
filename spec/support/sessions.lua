-- Helpers that the session specs share: a roster, the chips on a table and what the events add or take.
local sessions = {}

local DEFAULT_PROFILE = "tag"

-- The seat info of a bot of the given profile, which is "tag" when left out.
function sessions.bot(seat, profile_id)
    return {
        seat = seat, name = "Bot " .. seat, profile_id = profile_id or DEFAULT_PROFILE,
        character_id = "ch_" .. seat, difficulty = "normal",
    }
end

-- Seat 1 is the human and every other seat is a bot.
function sessions.roster(count, profile_id)
    local list = { { seat = 1, name = "Vos" } }
    for seat = 2, count do
        list[seat] = sessions.bot(seat, profile_id)
    end
    return list
end

function sessions.total_stacks(s)
    local sum = 0
    for _, entry in ipairs(s.seats) do
        sum = sum + entry.stack
    end
    return sum
end

function sessions.open_seat(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == "open" then
            return entry.seat
        end
    end
end

local function sum_of(events, event_type, field)
    local sum = 0
    for _, event in ipairs(events or {}) do
        sum = sum + (event.type == event_type and event[field] or 0)
    end
    return sum
end

-- The chips that new players bring to the table.
function sessions.injected(events)
    return sum_of(events, "seated", "stack")
end

function sessions.raked(events)
    return sum_of(events, "rake_taken", "amount")
end

return sessions
