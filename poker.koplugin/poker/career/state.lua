local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local state = {}

local VERSION = 2
local STARTING_BANKROLL = 20000

state.VERSION = VERSION

function state.with(current, changes)
    local out = {}
    for k, v in pairs(current) do
        out[k] = v
    end
    for k, v in pairs(changes) do
        out[k] = v
    end
    return out
end

function state.without(current, key)
    local out = {}
    for k, v in pairs(current) do
        if k ~= key then
            out[k] = v
        end
    end
    return out
end

function state.appended(list, item, limit)
    local out = {}
    for index, value in ipairs(list) do
        out[index] = value
    end
    out[#out + 1] = item
    while limit and #out > limit do
        table.remove(out, 1)
    end
    return out
end

function state.unlocked_at(current, worth)
    local unlocked = {}
    for _, venue in ipairs(venues.all()) do
        unlocked[venue.id] = access.is_open(current, venue, worth)
    end
    return unlocked
end

local function starting_values(seed, stamp)
    return {
        version = VERSION,
        id = "career-" .. tostring(seed) .. (stamp and "-" .. tostring(stamp) or ""),
        seed = seed,
        bankroll = STARTING_BANKROLL,
        peak_bankroll = STARTING_BANKROLL,
        hands = 0,
        biggest_pot = 0,
        over = false,
        day = calendar.FIRST_DAY,
        reputation = 0,
    }
end

local function empty_records()
    return { met = {}, trophies = {}, busted_by = {}, invitations = {}, news = {}, results = {} }
end

function state.new(seed, stamp)
    local fresh = util.merge(starting_values(seed, stamp), empty_records())
    fresh.unlocked_venues = state.unlocked_at(fresh, STARTING_BANKROLL)
    return fresh
end

-- Chips on a cash table are still the player's money. Tournament chips are not, because the
-- buy-in already left the bankroll and only a prize brings money back.
function state.worth(current)
    local seated = current.seated
    if seated and seated.kind == "cash" then
        return current.bankroll + seated.chips
    end
    return current.bankroll
end

function state.raise_peak(current)
    return state.with(current, { peak_bankroll = math.max(current.peak_bankroll, state.worth(current)) })
end

local is_count, is_finite = util.is_count, util.is_finite
local STAKE_PHASES = { offered = true, active = true }

local function is_text(value)
    return type(value) == "string"
end

local function is_table(value)
    return type(value) == "table"
end

local function is_flag(value)
    return type(value) == "boolean"
end

local function map_of(map, test)
    if not is_table(map) then
        return false
    end
    for key, value in pairs(map) do
        if not (is_text(key) and test(value)) then
            return false
        end
    end
    return true
end

local function list_of(list, test)
    if not is_table(list) then
        return false
    end
    for _, item in ipairs(list) do
        if not test(item) then
            return false
        end
    end
    return true
end

local function is_met(record)
    return is_table(record) and is_count(record.hands) and is_finite(record.net)
end

local function is_news(entry)
    return is_table(entry) and is_count(entry.day) and is_text(entry.type)
end

local function is_result(entry)
    return is_table(entry) and is_text(entry.venue_id) and is_count(entry.placement) and is_count(entry.day)
end

local function is_trophy(entry)
    return is_table(entry) and is_text(entry.venue_id)
end

local function is_venue_id(id)
    return venues.get(id) ~= nil
end

local function valid_seated(seated)
    return seated == nil or (is_table(seated) and is_venue_id(seated.venue_id) and is_count(seated.chips)
        and is_count(seated.buy_in))
end

local function valid_stake(stake)
    return stake == nil or (is_table(stake) and STAKE_PHASES[stake.phase] == true and is_venue_id(stake.venue_id)
        and is_text(stake.backer) and is_count(stake.entry))
end

local function valid_totals(current)
    return is_count(current.bankroll) and is_count(current.peak_bankroll) and is_count(current.hands)
        and is_count(current.biggest_pot) and is_count(current.day, 1) and is_count(current.reputation)
        and is_flag(current.over) and (current.last_stake_day == nil or is_count(current.last_stake_day))
end

local function opens_a_venue(unlocked)
    for _, open in pairs(unlocked) do
        if open then
            return true
        end
    end
    return false
end

local function valid_unlocked(unlocked)
    return map_of(unlocked, is_flag) and opens_a_venue(unlocked)
end

local function valid_records(current)
    return map_of(current.met, is_met) and map_of(current.busted_by, is_count)
        and valid_unlocked(current.unlocked_venues) and map_of(current.invitations, is_text)
        and list_of(current.trophies, is_trophy) and list_of(current.news, is_news)
        and list_of(current.results, is_result)
end

-- Whether a career read from a file has the shape the rest of the game relies on.
function state.valid(current)
    return is_table(current) and valid_totals(current) and valid_records(current)
        and valid_seated(current.seated) and valid_stake(current.stake)
end

-- The tournament field kept beside the table of a saved run.
function state.valid_field(field)
    return field == nil or (is_table(field) and is_count(field.entrants) and is_count(field.remaining)
        and list_of(field.out, is_text))
end

return state
