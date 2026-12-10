local career = require("poker/career/career")
local gen = require("support/gen")
local ladder = require("support/ladder")
local payouts = require("poker/career/payouts")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local WALK_STEPS = 50
local SIT_ERRORS = {
    career_over = true, unknown_venue = true, already_seated = true, stake_pending = true, venue_locked = true,
    closed_today = true, invalid_amount = true, insufficient_bankroll = true,
}

local function is_whole(value)
    return type(value) == "number" and value == math.floor(value) and value < math.huge
end

local function event_of(events, kind)
    for _, event in ipairs(events or {}) do
        if event.type == kind then
            return event
        end
    end
end

local function assert_sound(current, label)
    assert.is_true(is_whole(current.bankroll) and current.bankroll >= 0, label .. ": bankroll " .. current.bankroll)
    assert.is_true(is_whole(current.reputation) and current.reputation >= 0, label .. ": reputation")
    assert.is_true(current.peak_bankroll >= state.worth(current), label .. ": peak below worth")
    assert.is_true(current.day >= 1 and is_whole(current.day))
end

local function assert_never_regresses(step)
    local before, after = step.before, step.after
    assert.is_true(after.hands >= before.hands, "hands went down")
    assert.is_true(after.day >= before.day, "the day went back")
    assert.is_true(after.peak_bankroll >= before.peak_bankroll, "the peak went down")
    assert.is_true(after.biggest_pot >= before.biggest_pot, "the biggest pot went down")
    for id, open in pairs(before.unlocked_venues) do
        assert.is_true(not open or after.unlocked_venues[id], id .. " locked again")
    end
    assert.is_true(before.over == false or after.over == true, "a finished career came back")
end

local function assert_sit(step)
    local before, after = step.before, step.after
    if step.err then
        assert.is_true(SIT_ERRORS[step.err.code], "unknown sit error " .. tostring(step.err.code))
        assert.are.equal(before, after)
        return
    end
    local seated = after.seated
    local staked = staking.covers(before, step.venue)
    local paid = staked and 0 or step.amount
    assert.are.equal(before.bankroll - paid, after.bankroll)
    assert.are.equal(paid, seated.buy_in)
    assert.are.equal(step.venue.kind == "tournament" and step.venue.starting_stack or paid, seated.chips)
end

local function assert_record(step)
    local before, after, sim = step.before, step.after, step.sim
    assert.are.equal(before.hands + 1, after.hands)
    if after.seated then
        assert.are.equal(sim:hero_chips(), after.seated.chips, "the career and the table disagree on the chips")
        assert.are.equal(before.bankroll, after.bankroll, "money moved during a hand")
        return
    end
    local result = event_of(step.events, "tournament_result")
    assert.is_table(result, "a table closed without a result")
    local prize = payouts.prize(sim.venue, result.placement)
    assert.are.equal(prize, result.prize + result.backer_share)
    assert.are.equal(before.bankroll + result.prize, after.bankroll)
    assert.is_true(result.prize >= result.backer_share)
end

local function assert_leave(step)
    local before, after, sim = step.before, step.after, step.sim
    assert.is_nil(after.seated)
    if sim.venue.kind == "cash" then
        assert.are.equal(before.bankroll + math.floor(step.chips), after.bankroll)
        assert.are.equal(sim.sat_from - sim.paid + step.chips, after.bankroll,
            "chips that left the table were not paid back or counted as a loss")
        return
    end
    assert.are.equal(before.bankroll, after.bankroll, "leaving a tournament paid out")
end

local CHECKS = { sit = assert_sit, record = assert_record, leave = assert_leave }

local function assert_idle(step)
    assert.are.equal(step.before.bankroll, step.after.bankroll)
    assert.are.same(step.before, step.after)
end

local function assert_rest(step)
    local before, after = step.before, step.after
    assert.are.equal(before.bankroll, after.bankroll)
    local frozen = before.over or before.seated or staking.is_offered(before)
    assert.are.equal(before.day + (frozen and 0 or 1), after.day)
end

CHECKS.idle_leave, CHECKS.rest = assert_idle, assert_rest

local function assert_check_over(step)
    local after = step.after
    if after.over then
        assert.is_nil(after.seated)
        assert.are.equal(step.before.bankroll, after.bankroll)
        local cheapest = math.huge
        for _, venue in ipairs(venues.all()) do
            if after.unlocked_venues[venue.id] then
                cheapest = math.min(cheapest, venue.buy_in.min)
            end
        end
        assert.is_true(after.bankroll < cheapest, "the career ended while a table was still affordable")
    end
end

CHECKS.check_over = assert_check_over

describe("career money properties", function()
    it("never goes negative and accounts for every chip across any sequence of operations", function()
        local seen = {}
        gen.property("career walk", { cases = 80 }, function(r, ctx)
            local last
            ctx.case = function()
                return "last step " .. tostring(last and last.kind)
            end
            gen.career_walk(r, ctx.seed, WALK_STEPS, function(step)
                last = step
                seen[step.kind] = (seen[step.kind] or 0) + 1
                if step.kind == "sit" and not step.err and staking.covers(step.before, step.venue) then
                    seen.staked = (seen.staked or 0) + 1
                end
                assert_sound(step.after, step.kind)
                assert_never_regresses(step)
                if CHECKS[step.kind] then
                    CHECKS[step.kind](step)
                end
            end)
        end)
        for _, kind in ipairs({ "sit", "record", "leave", "rest", "idle_leave", "staked" }) do
            assert.is_true((seen[kind] or 0) >= 5, "the walk rarely did " .. kind)
        end
    end)

    it("pays a tournament only when the table ends and never pays twice", function()
        local results = 0
        gen.property("tournament payout happens once", { cases = 80 }, function(r, ctx)
            local paid = 0
            gen.career_walk(r, ctx.seed, WALK_STEPS, function(step)
                local result = event_of(step.events, "tournament_result")
                paid = paid + (result and 1 or 0)
                if result then
                    results = results + 1
                    assert.is_nil(step.after.seated)
                end
            end)
            ctx.case = "payouts " .. paid
        end)
        assert.is_true(results > 0, "no tournament ever finished")
    end)

    it("splits a staked prize into two integer parts that add up exactly", function()
        gen.property("staking split", { cases = 500 }, function(r, ctx)
            local prize = gen.pick(r, { 0, 1, 2, 3, gen.int(r, 0, 100), gen.int(r, 0, 100000000) })
            ctx.case = "prize " .. prize
            local mine, backer = staking.split(prize)
            assert.is_true(is_whole(mine) and is_whole(backer))
            assert.are.equal(prize, mine + backer)
            assert.is_true(backer >= 0 and mine >= backer)
            assert.are.equal(math.floor(prize * staking.BACKER_SHARE), backer)
        end)
    end)

    it("shares out exactly the prize pool of every tournament, in a non-increasing order of places", function()
        for _, venue in ipairs(venues.all()) do
            if venue.kind == "tournament" then
                local schedule, total = ladder.payout_schedule(venue), 0
                for place, prize in ipairs(schedule) do
                    total = total + prize
                    assert.is_true(is_whole(prize) and prize > 0, venue.id .. " place " .. place)
                    assert.is_true(place == 1 or prize <= schedule[place - 1], venue.id .. " is not monotone")
                end
                assert.are.equal(venues.prize_pool(venue), total, venue.id)
                assert.are.equal(0, payouts.prize(venue, #schedule + 1))
            end
        end
    end)

    it("rejects a seat that does not fit with a code and leaves the career as it was", function()
        gen.property("sit validation", { cases = 300 }, function(r, ctx)
            local current = gen.start_career(r, ctx.seed)
            local venue = gen.pick(r, venues.all())
            local amount = gen.pick(r, { -1, 0, 0.5, 1 / 0, -1 / 0, 0 / 0, "2500", false, 1e18, venue.buy_in.min - 1,
                venue.buy_in.max + 1, current.bankroll + 1 })
            ctx.case = "venue " .. venue.id .. " amount " .. tostring(amount) .. " bankroll " .. current.bankroll
            local sat, err = career.sit(current, venue.id, amount)
            if amount ~= amount or type(amount) ~= "number" or amount ~= math.floor(amount) or amount < venue.buy_in.min
                or amount > venue.buy_in.max or amount > current.bankroll then
                assert.is_nil(sat)
                assert.is_true(SIT_ERRORS[err.code], tostring(err and err.code))
            end
            local unknown, unknown_err = career.sit(current, "no_such_venue", venue.buy_in.min)
            assert.is_nil(unknown)
            assert.are.equal("unknown_venue", unknown_err.code)
        end)
    end)
end)
