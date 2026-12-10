local ai_fallbacks = require("support/ai_fallbacks")
local freeze = require("support/freeze")
local career_record = require("poker/career/record")
local state = require("poker/career/state")

ai_fallbacks.install()

local access = require("poker/career/access")
local career = require("poker/career/career")
local payouts = require("poker/career/payouts")
local venues = require("poker/career/venues")

local HERO, ROCIO, MARCELO = 1, 2, 3
local HOME, SECOND_CASH, TOURNAMENT = "home_game", "westbury_arms", "sunday_deepstack"
local HOME_BUY_IN = 2000
local STARTING_BANKROLL = 20000
local BIG_BLIND = 50

local ROSTER = {
    { seat = HERO, name = "Vos" },
    { seat = ROCIO, name = "Rocio", profile_id = "rock", character_id = "ch_001" },
    { seat = MARCELO, name = "Marcelo", profile_id = "station", character_id = "ch_002" },
}

local function stacks_of(hero, others)
    return { hero, others, others }
end

-- A finished hand reduced to the events the career reads. winners are seat numbers.
local function hand_record(spec)
    local events = {
        { type = "hand_started", hand_number = spec.number or 1, button = 1,
            stacks = stacks_of(spec.start, spec.other or 10000),
            config = { seats = 3, small_blind = 25, big_blind = BIG_BLIND, ante = 0 } },
    }
    for _, seat in ipairs(spec.dealt or { HERO, ROCIO, MARCELO }) do
        events[#events + 1] = { type = "hole_dealt", seat = seat, cards = { 0, 1 } }
    end
    if spec.folded then
        events[#events + 1] = { type = "acted", seat = HERO, action = "fold", to = 0, added = 0, stack_after = 0 }
    end
    events[#events + 1] = { type = "pot_awarded", pot_index = 1, amount = spec.pot or 100,
        winners = spec.winners or { HERO } }
    events[#events + 1] = { type = "hand_ended", stacks = stacks_of(spec.finish, spec.other or 10000) }
    for _, extra in ipairs(spec.extra or {}) do
        events[#events + 1] = extra
    end
    return { version = 1, hand_number = spec.number or 1, mode = "cash", roster = ROSTER, events = events }
end

local function seated_at_home()
    return assert(career.sit(state.new(1), HOME, HOME_BUY_IN))
end

local function rich_career(bankroll, day)
    local current = state.new(1)
    local unlocked = {}
    for _, venue in ipairs(venues.all()) do
        unlocked[venue.id] = true
    end
    local copy = freeze.deep_copy(current)
    copy.bankroll, copy.peak_bankroll, copy.unlocked_venues = bankroll, bankroll, unlocked
    copy.day = day or copy.day
    return copy
end

local function find_event(events, kind)
    for _, event in ipairs(events) do
        if event.type == kind then return event end
    end
end

local function types_of(events)
    local out = {}
    for i, event in ipairs(events) do
        out[i] = event.type
    end
    return out
end

describe("a new career", function()
    it("starts with 200 dollars and only the first venue open", function()
        local current = state.new(42)
        assert.are.equal(STARTING_BANKROLL, current.bankroll)
        assert.are.equal(STARTING_BANKROLL, current.peak_bankroll)
        assert.is_true(current.unlocked_venues[HOME])
        assert.is_false(current.unlocked_venues[SECOND_CASH])
        assert.is_false(current.over)
        assert.are.equal(0, current.hands)
    end)
end)

describe("sitting and leaving", function()
    it("moves the buy-in out of the bankroll and the chips back in", function()
        local seated = seated_at_home()
        assert.are.equal(STARTING_BANKROLL - HOME_BUY_IN, seated.bankroll)
        local left = career.leave(seated, HOME, 1700)
        assert.are.equal(STARTING_BANKROLL - HOME_BUY_IN + 1700, left.bankroll)
        assert.is_nil(left.seated)
    end)

    it("conserves money when the player walks away with nothing", function()
        local left = career.leave(seated_at_home(), HOME, 0)
        assert.are.equal(STARTING_BANKROLL - HOME_BUY_IN, left.bankroll)
    end)

    it("leaves the earlier state untouched", function()
        local before = state.new(1)
        freeze.assert_unchanged(before, function()
            return career.leave(assert(career.sit(before, HOME, HOME_BUY_IN)), HOME, 100)
        end)
    end)

    it("refuses a seat that is locked, unknown, too cheap, too dear or beyond the bankroll", function()
        local function code_of(current, venue, amount)
            local _, err = career.sit(current, venue, amount)
            return err and err.code
        end
        local buy_in = venues.get(HOME).buy_in
        local fresh = state.new(1)
        assert.are.equal("venue_locked", code_of(fresh, SECOND_CASH, venues.get(SECOND_CASH).buy_in.min))
        assert.are.equal("unknown_venue", code_of(fresh, "nowhere", 100))
        assert.are.equal("invalid_amount", code_of(fresh, HOME, buy_in.min - 1))
        assert.are.equal("invalid_amount", code_of(fresh, HOME, buy_in.max + 1))
        assert.are.equal("invalid_amount", code_of(fresh, HOME, buy_in.min + 0.5))
        assert.are.equal("already_seated", code_of(seated_at_home(), HOME, buy_in.min))
        local poor = freeze.deep_copy(fresh)
        poor.bankroll = buy_in.min + 500
        assert.are.equal("insufficient_bankroll", code_of(poor, HOME, buy_in.min + 501))
        assert.is_truthy(career.sit(poor, HOME, buy_in.min))
    end)
end)

describe("recording a hand", function()
    it("counts the hand and keeps the biggest pot the player did not fold", function()
        local after = career_record.apply(seated_at_home(), hand_record({ start = 2000, finish = 2400, pot = 900 }))
        after = career_record.apply(after, hand_record({ start = 2400, finish = 2300, pot = 4000, folded = true }))
        assert.are.equal(2, after.hands)
        assert.are.equal(900, after.biggest_pot)
    end)

    it("meets each character once and keeps a record against them", function()
        local first, events = career_record.apply(seated_at_home(), hand_record({ start = 2000, finish = 2400 }))
        assert.are.same({ "character_met", "character_met" }, types_of(events))
        local second, again = career_record.apply(first, hand_record({ start = 2400, finish = 2300, number = 2 }))
        assert.are.same({}, again)
        assert.are.same({ hands = 2, net = 300 }, second.met.ch_001)
    end)

    it("ignores characters that were not dealt in", function()
        local after = career_record.apply(seated_at_home(),
            hand_record({ start = 2000, finish = 2100, dealt = { HERO, ROCIO } }))
        assert.is_not_nil(after.met.ch_001)
        assert.is_nil(after.met.ch_002)
    end)

    it("credits the characters who took the last chips of the player", function()
        local after = career_record.apply(seated_at_home(),
            hand_record({ start = 2000, finish = 0, winners = { MARCELO } }))
        assert.are.same({ ch_002 = 1 }, after.busted_by)
    end)

    it("unlocks venues by the money the player owns, table chips included", function()
        local target = venues.get(SECOND_CASH)
        local chips = target.unlock_bankroll - (STARTING_BANKROLL - HOME_BUY_IN) + 1
        local after, events = career_record.apply(seated_at_home(), hand_record({ start = 2000, finish = chips }))
        assert.is_true(after.unlocked_venues[SECOND_CASH])
        assert.are.same({ type = "venue_unlocked", venue_id = SECOND_CASH }, events[#events])
        assert.are.equal(STARTING_BANKROLL - HOME_BUY_IN + chips, after.peak_bankroll)
    end)

    it("unlocks by bankroll alone only the venues that ask for nothing else, and never locks one again", function()
        local top
        for _, venue in ipairs(venues.all()) do
            if access.is_open(state.new(1), venue, venue.unlock_bankroll) then top = venue end
        end
        local after, events = career_record.apply(seated_at_home(),
            hand_record({ start = 2000, finish = top.unlock_bankroll }))
        local unlocked = {}
        for _, event in ipairs(events) do
            if event.type == "venue_unlocked" then
                unlocked[#unlocked + 1] = event.venue_id
            end
        end
        local expected = {}
        for _, venue in ipairs(venues.all()) do
            local open = access.is_open(state.new(1), venue, top.unlock_bankroll)
            if venue.unlock_bankroll > STARTING_BANKROLL and open then
                expected[#expected + 1] = venue.id
            end
        end
        assert.are.same(expected, unlocked)
        local broke = career_record.apply(after, hand_record({ start = top.unlock_bankroll, finish = 0, number = 2 }))
        assert.is_true(broke.unlocked_venues[top.id])
    end)
end)

describe("tournaments", function()
    local venue = venues.get(TOURNAMENT)
    local ENTRY = venue.buy_in.min
    local RICH = 10 * ENTRY

    local function seated_in_tournament()
        local rich = rich_career(RICH, venue.weekday)
        return assert(career.sit(rich, TOURNAMENT, ENTRY))
    end

    local function finish(placement, session_events)
        local extra = { { type = "game_over", placement = placement, winner_seat = placement == 1 and HERO or ROCIO } }
        local record = hand_record({
            start = 3000, finish = placement == 1 and 18000 or 0, extra = not session_events and extra,
        })
        return career_record.apply(seated_in_tournament(), record, session_events and extra or nil)
    end

    it("charges the whole entry and gives the player starting chips that are not money", function()
        local seated = seated_in_tournament()
        assert.are.equal(RICH - ENTRY, seated.bankroll)
        assert.are.equal(venue.starting_stack, seated.seated.chips)
        assert.are.equal(RICH - ENTRY, career.leave(seated, TOURNAMENT, 9000).bankroll)
    end)

    it("pays the prize and clears the seat when the tournament ends", function()
        for _, placement in ipairs({ 1, 2, payouts.places(venue), payouts.places(venue) + 1 }) do
            local after = finish(placement)
            assert.are.equal(RICH - ENTRY + payouts.prize(venue, placement), after.bankroll, "place " .. placement)
            assert.is_nil(after.seated)
        end
    end)

    it("awards a trophy only for the win and reads game_over from the session events too", function()
        local won, events = finish(1)
        assert.are.same({ { venue_id = TOURNAMENT, hand_number = 1 } }, won.trophies)
        assert.are.same({ type = "trophy_won", venue_id = TOURNAMENT }, find_event(events, "trophy_won"))
        local lost = finish(2, true)
        assert.are.same({}, lost.trophies)
        assert.are.equal(RICH - ENTRY + payouts.prize(venue, 2), lost.bankroll)
    end)

    it("pays nothing while the tournament is still running", function()
        local after = career_record.apply(seated_in_tournament(), hand_record({ start = 3000, finish = 9000 }))
        assert.are.equal(RICH - ENTRY, after.bankroll)
        assert.is_not_nil(after.seated)
    end)
end)

describe("the end of a career", function()
    local function with_bankroll(amount)
        local current = freeze.deep_copy(state.new(1))
        current.bankroll = amount
        return current
    end

    it("ends exactly when the bankroll cannot pay the cheapest buy-in", function()
        local cheapest = venues.get(HOME).buy_in.min
        local _, enough = career.check_over(with_bankroll(cheapest))
        local ended, over, events = career.check_over(with_bankroll(cheapest - 1))
        assert.is_false(enough)
        assert.is_true(over)
        assert.is_true(ended.over)
        assert.are.equal("career_over", events[1].type)
    end)

    it("measures the end against the cheapest unlocked venue, even when a locked one costs less", function()
        local needed = venues.get(SECOND_CASH).buy_in.min
        local current = with_bankroll(needed - 1)
        current.unlocked_venues = { [SECOND_CASH] = true }
        assert.is_true(current.bankroll >= venues.get(HOME).buy_in.min)
        assert.are.equal(needed, career.cheapest_buy_in(current))
        local _, over = career.check_over(current)
        assert.is_true(over)
    end)

    it("waits while the player still has chips on a table", function()
        local seated = career.sit(with_bankroll(HOME_BUY_IN), HOME, HOME_BUY_IN)
        local broke = freeze.deep_copy(seated)
        broke.bankroll = 0
        local _, over = career.check_over(broke)
        assert.is_false(over)
    end)

    it("reports the career once and refuses new tables afterwards", function()
        local ended = career.check_over(with_bankroll(1))
        local _, over, events = career.check_over(ended)
        assert.is_true(over)
        assert.are.same({}, events)
        local _, err = career.sit(ended, HOME, HOME_BUY_IN)
        assert.are.equal("career_over", err.code)
    end)

    it("summarizes the career for the end screen", function()
        local played = career_record.apply(seated_at_home(),
            hand_record({ start = 2000, finish = 0, winners = { MARCELO }, pot = 5000 }))
        local summary = career.summary(played)
        assert.are.equal(1, summary.hands)
        assert.are.equal(5000, summary.biggest_pot)
        assert.are.equal(STARTING_BANKROLL, summary.peak_bankroll)
        assert.are.equal(2, summary.characters_met)
        assert.are.equal(1, summary.venues_unlocked)
        assert.are.equal(0, summary.trophies)
        assert.are.same({ ch_002 = 1 }, summary.busted_by)
        assert.are.equal(1, summary.days)
    end)
end)
