local field = require("poker/career/field")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local tables = require("poker/career/tables")

local field_table = {}

local HERO = 1

local function active_stacks(current)
    local count, chips = 0, 0
    for _, entry in ipairs(current.seats) do
        if entry.status == "active" then
            count, chips = count + 1, chips + entry.stack
        end
    end
    return count, chips
end

local function busted_characters(current, events)
    local ids = {}
    for _, event in ipairs(events) do
        local entry = event.type == "eliminated" and event.seat ~= HERO and current.seats[event.seat]
        local info = entry and entry.info
        if info and info.character_id then
            ids[#ids + 1] = info.character_id
        end
    end
    return ids
end

-- Finishes a hand at the player's table while the rest of the field plays on in the background. The
-- other tables lose players with the blinds of the current level, and the placements count the players
-- still alive away from this table.
function field_table.finish(args)
    local current, venue = args.session, args.venue
    local seated, chips = active_stacks(current)
    local elsewhere = args.field.remaining - seated
    local average = field.average_stack(venue, chips, elsewhere)
    local generator = rng.derive(args.seed + args.hand.hand_number, "field")
    local level = current.mode.levels[current.level]
    local dropped = field.drop(elsewhere, venue.seats, level.big_blind, average, generator)
    local finished, events = session.finish_hand(current, args.hand, { elsewhere = elsewhere - dropped })
    local busted = busted_characters(current, events)
    return finished, events, field.bust(args.field, busted, dropped)
end

local function set_of(list)
    local out = {}
    for _, id in ipairs(list) do
        out[id] = true
    end
    return out
end

local function seat_from_field(args, current, seat)
    local seated, chips = active_stacks(current)
    local elsewhere = args.field.remaining - seated
    if elsewhere <= 0 then
        return current
    end
    local generator = rng.derive(args.seed + args.hand_number, "seat" .. seat)
    local average = field.average_stack(args.venue, chips, elsewhere)
    local available = field.total_chips(args.venue) - chips - (elsewhere - 1)
    local stack = field.refill_stack(average, available, generator)
    local info = tables.replace_busted(args.career, current, args.venue.id, generator,
        { avoid = set_of(args.field.out), stack = stack })
    if not info then
        return current
    end
    return (session.seat(current, info, stack))
end

-- Seats that opened while players are still waiting elsewhere fill up again, so the table keeps six
-- players until the final table.
function field_table.refill(args)
    local current = args.session
    for _, event in ipairs(args.events) do
        if event.type == "seat_opened" and not current.over then
            current = seat_from_field(args, current, event.seat)
        end
    end
    return current
end

return field_table
