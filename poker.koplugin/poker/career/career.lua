local calendar = require("poker/career/calendar")
local kinds = require("poker/core/engine/kinds")
local progress = require("poker/career/progress")
local reputation = require("poker/career/reputation")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local career = {}

local HALL_OF_FAME_SIZE = 20

local function valid_amount(venue, amount)
    return util.is_count(amount) and amount >= venue.buy_in.min and amount <= venue.buy_in.max
end

local function table_error(current, venue, staked)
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
end

local function money_error(current, venue, amount)
    if not valid_amount(venue, amount) then
        return "invalid_amount"
    end
    if amount > current.bankroll then
        return "insufficient_bankroll"
    end
end

local function sit_error(current, venue, amount, staked)
    local code = table_error(current, venue, staked)
    if code or staked then
        return code
    end
    return money_error(current, venue, amount)
end

-- A tournament buy-in buys a seat, and the chips are the venue starting stack, so they are not money.
local function table_chips(venue, amount)
    return venue.kind == kinds.TOURNAMENT and venue.starting_stack or amount
end

-- A backer who covers the entry means the player pays nothing and brings no money to the table.
function career.sit(current, venue_id, amount)
    local venue = venues.get(venue_id)
    local staked = venue ~= nil and staking.covers(current, venue)
    local paid = staked and 0 or amount
    local code = sit_error(current, venue, paid, staked)
    if code then
        return util.fail(code, venue_id)
    end
    local seated = { venue_id = venue.id, kind = venue.kind, buy_in = paid, chips = table_chips(venue, paid) }
    return util.merge(current, { bankroll = current.bankroll - paid, seated = seated })
end

local function add_reputation(current, points)
    return util.merge(current, { reputation = current.reputation + points })
end

local function cash_back(seated, chips)
    return seated.kind == kinds.CASH and math.max(0, math.floor(chips or 0)) or 0
end

local function release(current, amount)
    return state.without(util.merge(current, { bankroll = current.bankroll + amount }), "seated")
end

-- A table that cannot be restored gives its money back: the chips of a cash table, the buy-in of a tournament.
function career.refund(current)
    local seated = current.seated
    if not seated then
        return current
    end
    local amount = math.floor(seated.kind == kinds.CASH and seated.chips or seated.buy_in)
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
    return progress.refresh(util.merge(current, { day = current.day + 1 }))
end

function career.rest(current)
    if current.over or current.seated or staking.is_offered(current) then
        return current, {}
    end
    return career.pass_day(current)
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
        busted_by = util.copy(current.busted_by),
        reputation = current.reputation,
        days = current.day,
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
        return util.merge(current, { stake = offer }), false, { { type = "stake_offered", stake = offer } }
    end
    local ended = util.merge(current, { over = true })
    return ended, true, { { type = "career_over", summary = career.summary(ended) } }
end

function career.decline_stake(current)
    if not staking.is_offered(current) then
        return current, false
    end
    return career.check_over(staking.clear(current))
end

function career.hall_add(hall, summary)
    local out = util.copy(hall or {})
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

return career
