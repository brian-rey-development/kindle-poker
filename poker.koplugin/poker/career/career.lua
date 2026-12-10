local calendar = require("poker/career/calendar")
local library = require("poker/ai/library")
local progress = require("poker/career/progress")
local record = require("poker/career/record")
local reputation = require("poker/career/reputation")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local tables = require("poker/career/tables")
local venues = require("poker/career/venues")

local career = {}

local HALL_OF_FAME_SIZE = 20

local function failure(code, detail)
    return nil, { code = code, detail = detail }
end

function career.new(seed, stamp)
    return state.new(seed, stamp)
end

local function valid_amount(venue, amount)
    local is_whole = type(amount) == "number" and amount == math.floor(amount)
    return is_whole and amount >= venue.buy_in.min and amount <= venue.buy_in.max
end

local function sit_error(current, venue, amount, staked)
    if current.over then
        return "career_over"
    end
    if not venue then
        return "unknown_venue"
    end
    if current.seated then
        return "already_seated"
    end
    if staking.is_offered(current) then
        return "stake_pending"
    end
    if not (staked or current.unlocked_venues[venue.id]) then
        return "venue_locked"
    end
    if not calendar.is_open(venue, current.day) then
        return "closed_today"
    end
    if staked then
        return nil
    end
    if not valid_amount(venue, amount) then
        return "invalid_amount"
    end
    if amount > current.bankroll then
        return "insufficient_bankroll"
    end
end

-- A tournament buy-in buys a seat, and the chips are the venue starting stack, so they are not money.
local function table_chips(venue, amount)
    return venue.kind == "tournament" and venue.starting_stack or amount
end

-- A backer who covers the entry means the player pays nothing and brings no money to the table.
function career.sit(current, venue_id, amount)
    local venue = venues.get(venue_id)
    local staked = venue ~= nil and staking.covers(current, venue)
    local paid = staked and 0 or amount
    local code = sit_error(current, venue, paid, staked)
    if code then
        return failure(code, venue_id)
    end
    local seated = { venue_id = venue.id, kind = venue.kind, buy_in = paid, chips = table_chips(venue, paid) }
    return state.with(current, { bankroll = current.bankroll - paid, seated = seated })
end

local function add_reputation(current, points)
    return state.with(current, { reputation = current.reputation + points })
end

local function cash_back(seated, chips)
    return seated.kind == "cash" and math.max(0, math.floor(chips or 0)) or 0
end

local function release(current, amount)
    return state.without(state.with(current, { bankroll = current.bankroll + amount }), "seated")
end

-- A table that cannot be restored gives its money back: the chips of a cash table, the buy-in of a tournament.
function career.refund(current)
    local seated = current.seated
    if not seated then
        return current
    end
    local amount = math.floor(seated.kind == "cash" and seated.chips or seated.buy_in)
    return state.raise_peak(release(current, amount))
end

-- Cash chips go back to the bankroll. A tournament pays through record_hand when it ends, so leaving
-- one early gives nothing back and spends the stake that paid for it.
function career.leave(current, venue_id, chips, hands)
    local seated = current.seated
    if not seated or seated.venue_id ~= venue_id then
        return current
    end
    local venue, refund = venues.get(venue_id), cash_back(seated, chips)
    local left = release(current, refund)
    if staking.covers(left, venue) then
        left = staking.clear(left)
    end
    local points = reputation.for_session(venue, seated.buy_in, refund, hands or 0)
    return (progress.refresh(add_reputation(left, points)))
end

-- Each table session and each rest takes one day.
function career.pass_day(current)
    return progress.refresh(state.with(current, { day = current.day + 1 }))
end

function career.rest(current)
    if current.over or current.seated or staking.is_offered(current) then
        return current, {}
    end
    return career.pass_day(current)
end

function career.record_hand(current, hand_record, session_events)
    return record.apply(current, hand_record, session_events)
end

local function cheapest_buy_in(current)
    local cheapest
    for _, venue in ipairs(venues.all()) do
        local is_open = current.unlocked_venues[venue.id]
        if is_open and (not cheapest or venue.buy_in.min < cheapest) then
            cheapest = venue.buy_in.min
        end
    end
    return cheapest
end

local function busted_by_list(current)
    local list = {}
    for id, count in pairs(current.busted_by) do
        local character = library.get(id)
        list[#list + 1] = { character_id = id, name = character and character.name or id, count = count }
    end
    table.sort(list, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.character_id < b.character_id
    end)
    return list
end

local function count_keys(map, only_true)
    local n = 0
    for _, value in pairs(map) do
        n = n + ((not only_true or value) and 1 or 0)
    end
    return n
end

function career.summary(current)
    return {
        id = current.id,
        seed = current.seed,
        bankroll = current.bankroll,
        peak_bankroll = current.peak_bankroll,
        hands = current.hands,
        biggest_pot = current.biggest_pot,
        trophies = #current.trophies,
        venues_unlocked = count_keys(current.unlocked_venues, true),
        characters_met = count_keys(current.met, false),
        busted_by = busted_by_list(current),
        reputation = current.reputation,
        day = current.day,
    }
end

-- The career ends for good once the bankroll no longer covers the cheapest buy-in of an unlocked
-- venue. While the player is seated the chips on the table still count, and a player with a name and
-- a backer gets a stake offer before the end.
function career.check_over(current)
    if current.over then
        return current, true, {}
    end
    if current.seated or current.stake or current.bankroll >= cheapest_buy_in(current) then
        return current, false, {}
    end
    local offer = staking.offer(current)
    if offer then
        return state.with(current, { stake = offer }), false, { { type = "stake_offered", stake = offer } }
    end
    local ended = state.with(current, { over = true })
    return ended, true, { { type = "career_over", summary = career.summary(ended) } }
end

function career.accept_stake(current)
    return staking.accept(current)
end

function career.decline_stake(current)
    if not staking.is_offered(current) then
        return current, false
    end
    return career.check_over(staking.clear(current))
end

function career.hall_add(hall, summary)
    local out = {}
    for i, entry in ipairs(hall or {}) do
        out[i] = entry
    end
    out[#out + 1] = summary
    table.sort(out, function(a, b)
        if a.peak_bankroll ~= b.peak_bankroll then
            return a.peak_bankroll > b.peak_bankroll
        end
        return a.hands > b.hands
    end)
    while #out > HALL_OF_FAME_SIZE do
        out[#out] = nil
    end
    return out
end

career.build_table = tables.build
career.replace_busted = tables.replace_busted

return career
