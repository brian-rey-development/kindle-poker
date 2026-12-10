local util = require("poker/core/util")
local ai_fallbacks = require("support/ai_fallbacks")

ai_fallbacks.install()

local career = require("poker/career/career")
local payouts = require("poker/career/payouts")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local venues = require("poker/career/venues")
local record = require("poker/career/record")

local BACKER = "ch_046"
local CHEAPEST = venues.get("sunday_deepstack")
local ENTRY = CHEAPEST.buy_in.min
local MIN_REPUTATION, MIN_HANDS_TOGETHER, COOLDOWN_DAYS = 20, 30, 14

local function broke(changes)
    local base = util.merge(state.new(1), {
        bankroll = 0, reputation = MIN_REPUTATION, day = CHEAPEST.weekday,
        met = { [BACKER] = { hands = MIN_HANDS_TOGETHER, net = 0 } },
    })
    return util.merge(base, changes or {})
end

local function hand_record(final_stack, game_over)
    local events = {
        { type = "hand_started", hand_number = 1, button = 1, stacks = { 5000, 5000 },
            config = { seats = 2, small_blind = 25, big_blind = 50, ante = 0 } },
        { type = "hole_dealt", seat = 1, cards = { 0, 1 } },
        { type = "hole_dealt", seat = 2, cards = { 2, 3 } },
        { type = "pot_awarded", pot_index = 1, amount = 100, winners = { 1 } },
        { type = "hand_ended", stacks = { final_stack, 10000 - final_stack } },
        game_over,
    }
    return { version = 1, hand_number = 1, mode = "tournament", roster = {}, events = events }
end

local function offered()
    local current = career.check_over(broke())
    return current
end

describe("a stake", function()
    it("is offered instead of the end only to a player with a name and a friend who knows their game", function()
        local current, over, events = career.check_over(broke())
        assert.is_false(over)
        assert.are.same({ phase = "offered", backer = BACKER, venue_id = CHEAPEST.id, entry = ENTRY }, current.stake)
        assert.are.equal("stake_offered", events[1].type)
        local unknown = career.check_over(broke({ reputation = MIN_REPUTATION - 1 }))
        assert.is_true(unknown.over)
        local few = { [BACKER] = { hands = MIN_HANDS_TOGETHER - 1, net = 0 } }
        local alone = career.check_over(broke({ met = few }))
        assert.is_true(alone.over)
    end)

    it("is not offered while the player can still pay a table or sits at one", function()
        local rich = career.check_over(broke({ bankroll = venues.get("home_game").buy_in.min }))
        assert.is_nil(rich.stake)
        assert.is_false(rich.over)
    end)

    it("blocks every other table until the player answers", function()
        local _, err = career.sit(offered(), "home_game", venues.get("home_game").buy_in.min)
        assert.are.equal("stake_pending", err.code)
    end)

    it("is accepted into a free seat in the tournament, with the entry paid by the backer", function()
        local current = staking.accept(offered())
        assert.is_true(staking.covers(current, CHEAPEST))
        local seated = assert(career.sit(current, CHEAPEST.id, 0))
        assert.are.equal(0, seated.bankroll)
        assert.are.equal(CHEAPEST.starting_stack, seated.seated.chips)
        assert.are.equal(0, seated.seated.buy_in)
    end)

    it("splits a prize in half with the backer, and the player keeps the odd cent", function()
        local mine, theirs = staking.split(1001)
        assert.are.same({ 501, 500 }, { mine, theirs })
        assert.are.same({ 500, 500 }, { staking.split(1000) })
    end)

    it("pays the player half of the prize and clears the stake when the tournament ends in the money", function()
        local seated = assert(career.sit(staking.accept(offered()), CHEAPEST.id, 0))
        local after, events = record.apply(seated, hand_record(9000, { type = "game_over", placement = 1,
            winner_seat = 1 }))
        local prize = payouts.prize(CHEAPEST, 1)
        local mine, backer = staking.split(prize)
        assert.are.equal(mine, after.bankroll)
        assert.is_nil(after.stake)
        assert.are.equal(CHEAPEST.weekday, after.last_stake_day)
        local result
        for _, event in ipairs(events) do
            if event.type == "tournament_result" then result = event end
        end
        assert.are.same({ BACKER, backer, mine }, { result.backer, result.backer_share, result.prize })
    end)

    it("ends the career when the player declines, and when the staked tournament pays nothing", function()
        local declined, over = career.decline_stake(offered())
        assert.is_true(over)
        assert.is_true(declined.over)
        local seated = assert(career.sit(staking.accept(offered()), CHEAPEST.id, 0))
        local busted = record.apply(seated, hand_record(0, { type = "game_over",
            placement = payouts.places(CHEAPEST) + 5, winner_seat = 2 }))
        local settled, ended = career.check_over(busted)
        assert.is_nil(busted.stake)
        assert.is_true(ended)
        assert.is_true(settled.over)
    end)

    it("is lost for the entry when the player leaves the tournament before it ends", function()
        local seated = assert(career.sit(staking.accept(offered()), CHEAPEST.id, 0))
        local left = career.leave(seated, CHEAPEST.id, 9000, 12)
        assert.is_nil(left.stake)
        assert.is_nil(left.seated)
        assert.is_true((career.check_over(left)).over)
    end)

    it("is not offered again for two weeks, so a bust cannot loop into a new stake", function()
        local current = broke({ last_stake_day = 10, day = 10 + COOLDOWN_DAYS - 1 })
        assert.is_nil(staking.offer(current))
        assert.is_not_nil(staking.offer(util.merge(current, { day = 10 + COOLDOWN_DAYS })))
    end)

    it("keeps one stake at a time", function()
        local current = offered()
        assert.is_nil(staking.offer(current))
        assert.are.equal(current.stake, (career.check_over(current)).stake)
    end)
end)
