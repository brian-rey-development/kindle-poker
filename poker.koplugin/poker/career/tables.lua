local cards = require("poker/core/cards")
local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")
local blinds = require("poker/career/blinds")
local library = require("poker/ai/library")
local venues = require("poker/career/venues")

local tables = {}

local HUMAN_SEAT = 1
local HUMAN_NAME = "Vos"
local DEFAULT_STACK_BIG_BLINDS = 100

local function failure(code, detail)
    return nil, { code = code, detail = detail }
end

local AVOIDED_RANK, MET_RANK = 2, 1

-- Characters to avoid come last and characters the player has not met come first, so each visit has a
-- chance to unlock someone new.
local function ranked(current, shuffled, avoid)
    local keyed = {}
    for index, character in ipairs(shuffled) do
        local score = (avoid[character.id] and AVOIDED_RANK or 0) + (current.met[character.id] and MET_RANK or 0)
        keyed[index] = { character = character, score = score, index = index }
    end
    table.sort(keyed, function(a, b)
        if a.score ~= b.score then
            return a.score < b.score
        end
        return a.index < b.index
    end)
    local out = {}
    for index, entry in ipairs(keyed) do
        out[index] = entry.character
    end
    return out
end

local function pick_characters(current, venue_id, excluded, count, rng, avoid)
    local available = {}
    for _, character in ipairs(library.for_venue(venue_id)) do
        if not excluded[character.id] then
            available[#available + 1] = character
        end
    end
    local ordered, picked = ranked(current, cards.shuffle(available, rng), avoid or {}), {}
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

local function tournament_mode(venue, seats)
    local mode, err = tournament.config({ seats = seats, starting_stack = venue.starting_stack })
    if not mode then
        return nil, err
    end
    local out = {}
    for k, v in pairs(mode) do
        out[k] = v
    end
    out.levels, out.replace_busted = blinds.ladder(venue), true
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

-- extra.avoid lists characters who already left the venue, and extra.stack replaces the starting stack.
function tables.replace_busted(current, session, venue_id, rng, extra)
    local seat = open_seat(session)
    if not seat then
        return failure("no_open_seat")
    end
    local options = extra or {}
    local picked = pick_characters(current, venue_id, seated_characters(session), 1, rng, options.avoid)
    if #picked == 0 then
        return failure("no_characters", venue_id)
    end
    return seat_info(picked[1], seat), options.stack or session.mode.starting_stack
end

return tables
