local access = require("poker/career/access")
local util = require("poker/core/util")
local ai_fallbacks = require("support/ai_fallbacks")

ai_fallbacks.install()

local calendar = require("poker/career/calendar")
local career = require("poker/career/career")
local invitations = require("poker/career/invitations")
local news = require("poker/career/news")
local payouts = require("poker/career/payouts")
local progress = require("poker/career/progress")
local reputation = require("poker/career/reputation")
local stages = require("poker/career/stages")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local PRIVATE = venues.get("westbourne_private")
local HOST, OTHER_HOST = "ch_046", "ch_044"
local ENOUGH_HANDS = 150
local STAGE_IDS = { "recreational", "local_regular", "professional", "international", "high_stakes", "elite" }
local WEEK = 7

local function career_with(changes)
    return util.merge(state.new(1), changes)
end

describe("stages", function()
    it("follow the highest bankroll and each one starts where the first venue of that stage opens", function()
        assert.are.equal("recreational", (stages.of(0)))
        local bankroll, index = 0, 1
        while stages.next(bankroll) do
            local upcoming = stages.next(bankroll)
            index = index + 1
            assert.are.same({ STAGE_IDS[index], index }, { stages.of(upcoming.floor) })
            assert.are.equal(STAGE_IDS[index - 1], (stages.of(upcoming.floor - 1)))
            bankroll = upcoming.floor
        end
        assert.are.equal(#STAGE_IDS, index)
    end)

    it("say what the next stage needs, and nothing at the top", function()
        local next_stage = stages.next(0)
        assert.are.equal("local_regular", next_stage.id)
        assert.are.same({ "local_regular", 2 }, { stages.of(next_stage.floor) })
        assert.is_nil(stages.next(math.huge))
    end)
end)

describe("the calendar", function()
    it("starts on a Monday, repeats every week and opens a venue only on its day", function()
        local sunday = venues.get("sunday_deepstack")
        assert.are.equal(1, calendar.weekday(1))
        assert.are.equal(7, calendar.weekday(7))
        assert.are.equal(1, calendar.weekday(8))
        assert.is_true(calendar.is_open(sunday, sunday.weekday))
        assert.is_true(calendar.is_open(sunday, sunday.weekday + WEEK))
        assert.is_false(calendar.is_open(sunday, sunday.weekday + 1))
        assert.is_true(calendar.is_open(venues.get("home_game"), 3))
    end)

    it("counts the days until a venue opens", function()
        local sunday = venues.get("sunday_deepstack")
        assert.are.equal(0, calendar.days_until(sunday, sunday.weekday))
        assert.are.equal(1, calendar.days_until(sunday, sunday.weekday - 1))
        assert.are.equal(WEEK - 1, calendar.days_until(sunday, sunday.weekday + 1))
        assert.are.equal(0, calendar.days_until(venues.get("home_game"), 4))
    end)

    it("advances one day for a rest, and not while seated or while an offer waits", function()
        local rested = career.rest(state.new(1))
        assert.are.equal(2, rested.day)
        local seated = assert(career.sit(state.new(1), "home_game", venues.get("home_game").buy_in.min))
        assert.are.equal(1, career.rest(seated).day)
        local offered = career_with({ stake = { phase = "offered", backer = HOST, venue_id = "sunday_deepstack",
            entry = 10000 } })
        assert.are.equal(1, career.rest(offered).day)
    end)
end)

describe("reputation", function()
    local function prestige(venue) return stages.index_of(venue.stage) end

    it("pays a win ten points a stage, a final table four and a cash two, and nothing outside the money", function()
        local venue = venues.get("european_open")
        local places = payouts.places(venue)
        assert.are.equal(10 * prestige(venue), reputation.for_tournament(venue, 1))
        assert.are.equal(4 * prestige(venue), reputation.for_tournament(venue, venue.seats))
        assert.are.equal(2 * prestige(venue), reputation.for_tournament(venue, places))
        assert.are.equal(0, reputation.for_tournament(venue, places + 1))
        assert.are.equal(0, reputation.for_tournament(venue, nil))
    end)

    it("pays more for the same result in a higher stage", function()
        local low, high = venues.get("sunday_deepstack"), venues.get("world_championship")
        assert.is_true(reputation.for_tournament(high, 1) > reputation.for_tournament(low, 1))
    end)

    it("counts a winning cash session of enough hands, and a pot of fifty big blinds or more", function()
        local venue = venues.get("central_club")
        assert.are.equal(prestige(venue), reputation.for_session(venue, 1000, 1500, 10))
        assert.are.equal(0, reputation.for_session(venue, 1000, 1500, 9))
        assert.are.equal(0, reputation.for_session(venue, 1000, 900, 80))
        assert.are.equal(1, reputation.for_pot({ net = 5000, big_blind = 100 }))
        assert.are.equal(0, reputation.for_pot({ net = 4900, big_blind = 100 }))
        assert.are.equal(0, reputation.for_pot({ net = -9000, big_blind = 100 }))
    end)

    it("is earned at the table: a cash session of a winner adds points when the player leaves", function()
        local venue = venues.get("home_game")
        local seated = assert(career.sit(state.new(1), venue.id, venue.buy_in.min))
        local won = career.leave(seated, venue.id, venue.buy_in.min * 2, 30)
        local lost = career.leave(seated, venue.id, math.floor(venue.buy_in.min / 2), 30)
        assert.is_true(won.reputation > 0)
        assert.are.equal(0, lost.reputation)
    end)
end)

describe("access to a venue", function()
    local VENUE = venues.get("montecarlo_high_roller")

    it("names what is missing in the order the player has to meet it", function()
        local blockers = access.blockers(career_with({ reputation = 5 }), VENUE, 0)
        assert.are.same({ "bankroll", "reputation" }, { blockers[1].kind, blockers[2].kind })
        assert.are.same({ VENUE.reputation, 5 }, { blockers[2].need, blockers[2].have })
    end)

    it("opens with enough bankroll and reputation, and a private game only with an invitation", function()
        local rich = VENUE.unlock_bankroll
        assert.is_true(access.is_open(career_with({ reputation = VENUE.reputation }), VENUE, rich))
        assert.is_false(access.is_open(career_with({ reputation = VENUE.reputation - 1 }), VENUE, rich))
        local without = career_with({ reputation = PRIVATE.reputation })
        assert.are.same({ "invitation" }, { access.blockers(without, PRIVATE, PRIVATE.unlock_bankroll)[1].kind })
        local invited = career_with({ reputation = PRIVATE.reputation, invitations = { [PRIVATE.id] = HOST } })
        assert.is_true(access.is_open(invited, PRIVATE, PRIVATE.unlock_bankroll))
    end)
end)

describe("invitations", function()
    local function known(hands, reputation_points)
        return career_with({
            reputation = reputation_points or PRIVATE.reputation,
            met = { [HOST] = { hands = hands, net = 0 } },
        })
    end

    it("come from a regular of the venue with 150 hands played together, once the reputation is there", function()
        local issued, events = invitations.check(known(ENOUGH_HANDS))
        assert.are.equal(HOST, issued[PRIVATE.id])
        assert.are.same({ { type = "invited", venue_id = PRIVATE.id, character_id = HOST } }, events)
    end)

    it("do not come with fewer hands, with too little reputation or from someone who never plays there", function()
        assert.is_nil(invitations.check(known(ENOUGH_HANDS - 1))[PRIVATE.id])
        assert.is_nil(invitations.check(known(ENOUGH_HANDS, PRIVATE.reputation - 1))[PRIVATE.id])
        local stranger = career_with({ reputation = PRIVATE.reputation, met = { ch_001 = { hands = 900, net = 0 } } })
        assert.is_nil(invitations.check(stranger)[PRIVATE.id])
    end)

    it("pick the regular with the most hands together, and arrive only once", function()
        local current = career_with({
            reputation = PRIVATE.reputation,
            met = { [OTHER_HOST] = { hands = 400, net = 0 }, [HOST] = { hands = 200, net = 0 } },
        })
        local issued = invitations.check(current)
        assert.are.equal(OTHER_HOST, issued[PRIVATE.id])
        local again, events = invitations.check(util.merge(current, { invitations = issued }))
        assert.are.same(issued, again)
        assert.are.same({}, events)
    end)

    it("unlock the venue and tell the player through the news when they come with the bankroll", function()
        local rich = util.merge(known(ENOUGH_HANDS), { bankroll = PRIVATE.unlock_bankroll })
        local after, events = progress.refresh(rich)
        assert.is_true(after.unlocked_venues[PRIVATE.id])
        local types = {}
        for _, event in ipairs(events) do types[event.type] = true end
        assert.is_true(types.invited and types.venue_unlocked and types.stage_up)
        local recent = news.recent(after)
        assert.are.equal(2, #recent)
    end)
end)

describe("the news", function()
    it("keeps only what is worth telling, at most eight, and shows two for three days", function()
        local current = state.new(1)
        for day = 1, 12 do
            current = news.push(util.merge(current, { day = day }), {
                { type = "stage_up", stage = "professional" }, { type = "acted" },
            })
        end
        assert.are.equal(8, #current.news)
        assert.are.equal(2, #news.recent(current))
        assert.are.equal(0, #news.recent(util.merge(current, { day = 20 })))
    end)
end)
