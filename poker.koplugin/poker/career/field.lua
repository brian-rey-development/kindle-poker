local payouts = require("poker/career/payouts")

local field = {}

local HAZARD_SCALE = 1.0
local MAX_HAZARD = 0.1
local MIN_GROUP = 2
local OUT_KEPT = 40
local MIN_STACK_SHARE, STACK_SPREAD = 0.6, 0.8

function field.new(venue)
    return { entrants = venue.field, remaining = venue.field, out = {} }
end

function field.total_chips(venue)
    return venue.field * venue.starting_stack
end

function field.status(current, venue)
    return {
        entrants = current.entrants,
        remaining = current.remaining,
        paid = payouts.places(venue),
        in_the_money = current.remaining <= payouts.places(venue),
        final_table = current.remaining <= venue.seats,
    }
end

-- Players away from the player's table, split into tables of six plus one smaller table.
local function table_sizes(count, seats)
    local sizes = {}
    while count > 0 do
        sizes[#sizes + 1] = math.min(seats, count)
        count = count - seats
    end
    return sizes
end

local function hazard(big_blind, average)
    return math.min(MAX_HAZARD, HAZARD_SCALE * big_blind / average)
end

-- Each other table loses at most one player per hand. The chance grows with the blinds against the
-- average stack, so the field thins out faster as the levels rise.
function field.drop(elsewhere, seats, big_blind, average, generator)
    if elsewhere <= 0 then
        return 0
    end
    local per_player, dropped = hazard(big_blind, average), 0
    for _, size in ipairs(table_sizes(elsewhere, seats)) do
        local chance = 1 - (1 - per_player) ^ math.max(size, MIN_GROUP)
        dropped = dropped + (generator:next_float() < chance and 1 or 0)
    end
    return math.min(dropped, elsewhere)
end

function field.average_stack(venue, table_chips, elsewhere)
    if elsewhere <= 0 then
        return 0
    end
    return math.max(1, (field.total_chips(venue) - table_chips) / elsewhere)
end

-- A player who comes from another table sits down with about the average stack of the field.
function field.refill_stack(average, available, generator)
    local share = MIN_STACK_SHARE + STACK_SPREAD * generator:next_float()
    return math.max(1, math.min(math.floor(average * share), available))
end

function field.bust(current, character_ids, dropped)
    local out = {}
    for index, id in ipairs(current.out) do
        out[index] = id
    end
    for _, id in ipairs(character_ids) do
        out[#out + 1] = id
    end
    while #out > OUT_KEPT do
        table.remove(out, 1)
    end
    return {
        entrants = current.entrants,
        remaining = current.remaining - #character_ids - dropped,
        out = out,
    }
end

return field
