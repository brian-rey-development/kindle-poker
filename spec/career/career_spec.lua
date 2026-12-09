local ai_fallbacks = require("support/ai_fallbacks")
local freeze = require("support/freeze")

ai_fallbacks.install()

local career = require("poker/career/career")
local venues = require("poker/career/venues")

local HERO, ROCIO, MARCELO = 1, 2, 3
local BAR_BUY_IN = 5000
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

local function seated_at_bar()
    return assert(career.sit(career.new(1), "bar", BAR_BUY_IN))
end

local function rich_career()
    local current = career.new(1)
    local unlocked = {}
    for _, venue in ipairs(venues.all()) do
        unlocked[venue.id] = true
    end
    local copy = freeze.deep_copy(current)
    copy.bankroll, copy.peak_bankroll, copy.unlocked_venues = 100000, 100000, unlocked
    return copy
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
        local current = career.new(42)
        assert.are.equal(STARTING_BANKROLL, current.bankroll)
        assert.are.equal(STARTING_BANKROLL, current.peak_bankroll)
        assert.is_true(current.unlocked_venues.bar)
        assert.is_false(current.unlocked_venues.club)
        assert.is_false(current.over)
        assert.are.equal(0, current.hands)
    end)
end)

describe("sitting and leaving", function()
    it("moves the buy-in out of the bankroll and the chips back in", function()
        local seated = seated_at_bar()
        assert.are.equal(STARTING_BANKROLL - BAR_BUY_IN, seated.bankroll)
        local left = career.leave(seated, "bar", 7200)
        assert.are.equal(STARTING_BANKROLL - BAR_BUY_IN + 7200, left.bankroll)
        assert.is_nil(left.seated)
    end)

    it("conserves money when the player walks away with nothing", function()
        local left = career.leave(seated_at_bar(), "bar", 0)
        assert.are.equal(STARTING_BANKROLL - BAR_BUY_IN, left.bankroll)
    end)

    it("leaves the earlier state untouched", function()
        local before = career.new(1)
        freeze.assert_unchanged(before, function()
            return career.leave(assert(career.sit(before, "bar", BAR_BUY_IN)), "bar", 100)
        end)
    end)

    it("refuses a seat that is locked, unknown, too cheap, too dear or beyond the bankroll", function()
        local function code_of(current, venue, amount)
            local _, err = career.sit(current, venue, amount)
            return err and err.code
        end
        local fresh = career.new(1)
        assert.are.equal("venue_locked", code_of(fresh, "club", 8000))
        assert.are.equal("unknown_venue", code_of(fresh, "nowhere", 100))
        assert.are.equal("invalid_amount", code_of(fresh, "bar", 1999))
        assert.are.equal("invalid_amount", code_of(fresh, "bar", 5001))
        assert.are.equal("invalid_amount", code_of(fresh, "bar", 2500.5))
        assert.are.equal("already_seated", code_of(seated_at_bar(), "bar", 2000))
        local poor = freeze.deep_copy(fresh)
        poor.bankroll = 3000
        assert.are.equal("insufficient_bankroll", code_of(poor, "bar", 4000))
        assert.is_truthy(career.sit(poor, "bar", 3000))
    end)
end)

describe("recording a hand", function()
    it("counts the hand and keeps the biggest pot the player did not fold", function()
        local after = career.record_hand(seated_at_bar(), hand_record({ start = 5000, finish = 5400, pot = 900 }))
        after = career.record_hand(after, hand_record({ start = 5400, finish = 5300, pot = 4000, folded = true }))
        assert.are.equal(2, after.hands)
        assert.are.equal(900, after.biggest_pot)
    end)

    it("meets each character once and keeps a record against them", function()
        local first, events = career.record_hand(seated_at_bar(), hand_record({ start = 5000, finish = 5400 }))
        assert.are.same({ "character_met", "character_met" }, types_of(events))
        local second, again = career.record_hand(first, hand_record({ start = 5400, finish = 5300, number = 2 }))
        assert.are.same({}, again)
        assert.are.same({ hands = 2, net = 300 }, second.met.ch_001)
    end)

    it("ignores characters that were not dealt in", function()
        local after = career.record_hand(seated_at_bar(),
            hand_record({ start = 5000, finish = 5100, dealt = { HERO, ROCIO } }))
        assert.is_not_nil(after.met.ch_001)
        assert.is_nil(after.met.ch_002)
    end)

    it("credits the characters who took the last chips of the player", function()
        local after = career.record_hand(seated_at_bar(),
            hand_record({ start = 5000, finish = 0, winners = { MARCELO } }))
        assert.are.same({ ch_002 = 1 }, after.busted_by)
    end)

    it("unlocks venues by the money the player owns, table chips included", function()
        local after, events = career.record_hand(seated_at_bar(), hand_record({ start = 5000, finish = 15000 }))
        assert.is_true(after.unlocked_venues.club)
        assert.are.same({ type = "venue_unlocked", venue_id = "club" }, events[#events])
        assert.are.equal(30000, after.peak_bankroll)
    end)

    it("unlocks several venues in the order of their bankroll and never locks one again", function()
        local after, events = career.record_hand(seated_at_bar(), hand_record({ start = 5000, finish = 2100000 }))
        local unlocked = {}
        for _, event in ipairs(events) do
            if event.type == "venue_unlocked" then
                unlocked[#unlocked + 1] = event.venue_id
            end
        end
        local expected = {}
        for _, venue in ipairs(venues.all()) do
            if venue.unlock_bankroll > STARTING_BANKROLL then
                expected[#expected + 1] = venue.id
            end
        end
        assert.are.same(expected, unlocked)
        local broke = career.record_hand(after, hand_record({ start = 2100000, finish = 0, number = 2 }))
        assert.is_true(broke.unlocked_venues.mesa_alta)
    end)
end)

describe("tournaments", function()
    local POOL = 6 * (27500 - 2500)

    local function seated_in_tournament()
        return assert(career.sit(rich_career(), "torneo_casino", 27500))
    end

    local function finish(placement, session_events)
        local extra = { { type = "game_over", placement = placement, winner_seat = placement == 1 and HERO or ROCIO } }
        local record = hand_record({
            start = 3000, finish = placement == 1 and 18000 or 0, extra = not session_events and extra,
        })
        return career.record_hand(seated_in_tournament(), record, session_events and extra or nil)
    end

    it("charges the whole buy-in and gives the player starting chips that are not money", function()
        local seated = seated_in_tournament()
        assert.are.equal(100000 - 27500, seated.bankroll)
        assert.are.equal(3000, seated.seated.chips)
        assert.are.equal(100000 - 27500, career.leave(seated, "torneo_casino", 9000).bankroll)
    end)

    it("pays 50, 30 and 20 percent of what the entrants put in after the fee", function()
        local expected = { [1] = 75000, [2] = 45000, [3] = 30000, [4] = 0 }
        local paid = 0
        for placement = 1, 3 do
            assert.are.equal(expected[placement], venues.payout(venues.get("torneo_casino"), placement))
            paid = paid + expected[placement]
        end
        assert.are.equal(POOL, paid)
    end)

    it("pays the prize and clears the seat when the tournament ends", function()
        for placement, prize in pairs({ [1] = 75000, [2] = 45000, [3] = 30000, [4] = 0 }) do
            local after = finish(placement)
            assert.are.equal(100000 - 27500 + prize, after.bankroll, "place " .. placement)
            assert.is_nil(after.seated)
        end
    end)

    it("awards a trophy only for the win and reads game_over from the session events too", function()
        local won, events = finish(1)
        assert.are.same({ { venue_id = "torneo_casino", hand_number = 1 } }, won.trophies)
        assert.are.same({ type = "trophy_won", venue_id = "torneo_casino" }, events[#events])
        local lost = finish(2, true)
        assert.are.same({}, lost.trophies)
        assert.are.equal(100000 - 27500 + 45000, lost.bankroll)
    end)

    it("pays nothing while the tournament is still running", function()
        local after = career.record_hand(seated_in_tournament(), hand_record({ start = 3000, finish = 9000 }))
        assert.are.equal(100000 - 27500, after.bankroll)
        assert.is_not_nil(after.seated)
    end)
end)

describe("the end of a career", function()
    local function with_bankroll(amount)
        local current = freeze.deep_copy(career.new(1))
        current.bankroll = amount
        return current
    end

    it("ends exactly when the bankroll cannot pay the cheapest buy-in", function()
        local cheapest = venues.get("bar").buy_in.min
        local _, enough = career.check_over(with_bankroll(cheapest))
        local ended, over, events = career.check_over(with_bankroll(cheapest - 1))
        assert.is_false(enough)
        assert.is_true(over)
        assert.is_true(ended.over)
        assert.are.equal("career_over", events[1].type)
    end)

    it("waits while the player still has chips on a table", function()
        local seated = career.sit(with_bankroll(2000), "bar", 2000)
        local broke = freeze.deep_copy(seated)
        broke.bankroll = 0
        local _, over = career.check_over(broke)
        assert.is_false(over)
    end)

    it("reports the career once and refuses new tables afterwards", function()
        local ended = career.check_over(with_bankroll(10))
        local _, over, events = career.check_over(ended)
        assert.is_true(over)
        assert.are.same({}, events)
        local _, err = career.sit(ended, "bar", 2000)
        assert.are.equal("career_over", err.code)
    end)

    it("summarizes the career for the end screen", function()
        local played = career.record_hand(seated_at_bar(),
            hand_record({ start = 5000, finish = 0, winners = { MARCELO }, pot = 5000 }))
        local summary = career.summary(played)
        assert.are.equal(1, summary.hands)
        assert.are.equal(5000, summary.biggest_pot)
        assert.are.equal(STARTING_BANKROLL, summary.peak_bankroll)
        assert.are.equal(2, summary.characters_met)
        assert.are.equal(1, summary.venues_unlocked)
        assert.are.equal(0, summary.trophies)
        assert.are.equal("ch_002", summary.busted_by[1].character_id)
        assert.are.equal(1, summary.busted_by[1].count)
    end)

    it("keeps the best careers first in the hall of fame and drops the worst past twenty", function()
        local hall
        for peak = 1, 25 do
            hall = career.hall_add(hall, { id = "c" .. peak, peak_bankroll = peak * 1000, hands = peak })
        end
        assert.are.equal(20, #hall)
        assert.are.equal(25000, hall[1].peak_bankroll)
        assert.are.equal(6000, hall[20].peak_bankroll)
    end)
end)
