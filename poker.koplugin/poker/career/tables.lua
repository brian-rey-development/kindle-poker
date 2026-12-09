local cards = require("poker/core/cards")
local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")
local library = require("poker/ai/library")
local venues = require("poker/career/venues")

local tables = {}

local HUMAN_SEAT = 1
local HUMAN_NAME = "Vos"
local DEFAULT_STACK_BIG_BLINDS = 100

local function failure(code, detail)
    return nil, { code = code, detail = detail }
end

-- Characters the player has not met come first, so each visit has a chance to unlock someone new.
local function unmet_first(current, shuffled)
    local fresh, known = {}, {}
    for _, character in ipairs(shuffled) do
        local list = current.met[character.id] and known or fresh
        list[#list + 1] = character
    end
    for _, character in ipairs(known) do
        fresh[#fresh + 1] = character
    end
    return fresh
end

local function pick_characters(current, venue_id, excluded, count, rng)
    local available = {}
    for _, character in ipairs(library.for_venue(venue_id)) do
        if not excluded[character.id] then
            available[#available + 1] = character
        end
    end
    local ordered, picked = unmet_first(current, cards.shuffle(available, rng)), {}
    for i = 1, math.min(count, #ordered) do
        picked[i] = ordered[i]
    end
    return picked
end

local function seat_info(character, seat)
    return {
        seat = seat,
        name = character.name,
        profile_id = character.profile_id,
        character_id = character.id,
        difficulty = character.difficulty,
    }
end

local function roster_of(characters)
    local roster = { { seat = HUMAN_SEAT, name = HUMAN_NAME } }
    for i, character in ipairs(characters) do
        roster[#roster + 1] = seat_info(character, HUMAN_SEAT + i)
    end
    return roster
end

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function cash_stack(current, venue)
    local seated = current.seated
    if seated and seated.venue_id == venue.id then
        return seated.buy_in
    end
    return clamp(DEFAULT_STACK_BIG_BLINDS * venue.big_blind, venue.buy_in.min, venue.buy_in.max)
end

-- Cash tables never rebuy, because every chip must come out of the bankroll through career.sit.
local function cash_mode(current, venue, seats)
    return cash.config({
        seats = seats,
        small_blind = venue.small_blind,
        big_blind = venue.big_blind,
        starting_stack = cash_stack(current, venue),
        rebuy = false,
        replace_busted = true,
        rake = venue.rake,
    })
end

-- The mode ladder starts below the venue blinds, so the levels begin at the venue blinds and
-- continue with the first mode levels that are higher.
local function venue_levels(venue, levels)
    local rising = {}
    for _, level in ipairs(levels) do
        if level.big_blind > venue.big_blind then
            rising[#rising + 1] = level
        end
    end
    local first = { small_blind = venue.small_blind, big_blind = venue.big_blind, ante = 0 }
    first.hands = rising[1] and rising[1].hands or 0
    table.insert(rising, 1, first)
    return rising
end

local function tournament_mode(venue, seats)
    local mode, err = tournament.config({ seats = seats, starting_stack = venue.starting_stack })
    if not mode then
        return nil, err
    end
    local out = {}
    for k, v in pairs(mode) do
        out[k] = v
    end
    out.levels = venue_levels(venue, mode.levels)
    return out
end

local function mode_for(current, venue, seats)
    if venue.kind == "tournament" then
        return tournament_mode(venue, seats)
    end
    return cash_mode(current, venue, seats)
end

function tables.build(current, venue_id, rng)
    local venue = venues.get(venue_id)
    if not venue then
        return failure("unknown_venue", venue_id)
    end
    local characters = pick_characters(current, venue_id, {}, venue.seats - 1, rng)
    if #characters == 0 then
        return failure("no_characters", venue_id)
    end
    local mode, err = mode_for(current, venue, #characters + 1)
    if not mode then
        return nil, err
    end
    return mode, roster_of(characters)
end

local function open_seat(session)
    for _, entry in ipairs(session.seats) do
        if entry.status == "open" then
            return entry.seat
        end
    end
end

local function seated_characters(session)
    local ids = {}
    for _, entry in ipairs(session.seats) do
        if entry.info and entry.info.character_id then
            ids[entry.info.character_id] = true
        end
    end
    return ids
end

function tables.replace_busted(current, session, venue_id, rng)
    local seat = open_seat(session)
    if not seat then
        return failure("no_open_seat")
    end
    local picked = pick_characters(current, venue_id, seated_characters(session), 1, rng)
    if #picked == 0 then
        return failure("no_characters", venue_id)
    end
    return seat_info(picked[1], seat), session.mode.starting_stack
end

return tables
