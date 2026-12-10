local state = require("poker/core/engine/state")
local statuses = require("poker/core/engine/statuses")
local draft = require("poker/core/engine/draft")
local util = require("poker/core/util")

local session_seats = {}

session_seats.HUMAN_SEAT = 1

local update = util.update

function session_seats.update(s, seat, changes)
    local seats = draft.slice(s.seats, 1)
    seats[seat] = update(s.seats[seat], changes)
    return update(s, { seats = seats })
end

function session_seats.count_status(s, status)
    local n = 0
    for _, entry in ipairs(s.seats) do
        if entry.status == status then
            n = n + 1
        end
    end
    return n
end

function session_seats.next_active(s, seat)
    local n = #s.seats
    for step = 1, n do
        local candidate = (seat - 1 + step) % n + 1
        if s.seats[candidate].status == statuses.ACTIVE then
            return candidate
        end
    end
end

function session_seats.roster_error(mode, roster)
    if type(mode) ~= "table" or type(roster) ~= "table" or #roster < state.MIN_PLAYERS then
        return { code = "invalid_roster" }
    end
    local taken = {}
    for _, info in ipairs(roster) do
        if taken[info.seat] or info.seat < 1 or info.seat > mode.seats then
            return { code = "invalid_roster", detail = info.seat }
        end
        taken[info.seat] = true
    end
end

function session_seats.build(mode, roster)
    local seats = {}
    for seat = 1, mode.seats do
        seats[seat] = { seat = seat, stack = 0, status = statuses.OPEN }
    end
    for _, info in ipairs(roster) do
        seats[info.seat] = {
            seat = info.seat,
            info = util.deep_copy(info),
            stack = mode.starting_stack,
            status = statuses.ACTIVE,
        }
    end
    return seats
end

function session_seats.stacks(s)
    local out = {}
    for _, entry in ipairs(s.seats) do
        if entry.status == statuses.ACTIVE then
            out[#out + 1] = { seat = entry.seat, stack = entry.stack }
        end
    end
    return out
end

function session_seats.without_mood(s, seat)
    local moods = {}
    for other, heat in pairs(s.moods) do
        moods[other] = other ~= seat and heat or nil
    end
    return update(s, { moods = moods })
end

return session_seats
