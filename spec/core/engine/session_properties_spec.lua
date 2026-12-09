local random_play = require("support/random_play")
local session = require("poker/core/engine/session")
local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")
local rng = require("poker/core/rng")
local freeze = require("support/freeze")

random_play.install_evaluator()

local SESSIONS = 60
local MAX_STEPS = 6000
local FORK_WINDOW = 120
local MAX_GAME_STEPS = 300

local function roster(count)
    local list = {}
    for seat = 1, count do
        list[seat] = { seat = seat, name = "Seat " .. seat, profile_id = seat > 1 and "tag" or nil }
    end
    return list
end

local function random_mode(seed)
    local seats = 3 + seed % 4
    if seed % 2 == 0 then
        return assert(tournament.config({ seats = seats, starting_stack = 1500, hands_per_level = 3 }))
    end
    return assert(cash.config({
        seats = seats,
        starting_stack = 1000,
        small_blind = 5,
        big_blind = 10,
        ante = seed % 3,
        rebuy = seed % 4 ~= 1,
        replace_busted = seed % 3 ~= 0,
        rake = seed % 5 == 0 and { percent = 5, cap = 20 } or nil,
    }))
end

local function injected(events)
    local sum = 0
    for _, event in ipairs(events) do
        sum = sum + (event.type == "rebought" and event.amount or 0) + (event.type == "seated" and event.stack or 0)
    end
    return sum
end

local function raked(events)
    local sum = 0
    for _, event in ipairs(events) do
        sum = sum + (event.type == "rake_taken" and event.amount or 0)
    end
    return sum
end

local function total_stacks(s)
    local sum = 0
    for _, entry in ipairs(s.seats) do
        sum = sum + entry.stack
    end
    return sum
end

local function run(s, driver, steps)
    local all, taken = {}, 0
    for _ = 1, steps do
        local events, done
        s, events, done = random_play.step(s, driver)
        taken = taken + 1
        for _, event in ipairs(events) do
            all[#all + 1] = event
        end
        if done then
            break
        end
    end
    return s, all, taken
end

describe("session properties over random games", function()
    it("conserves chips between hands, counting rebuys, new seats and rake", function()
        for seed = 1, SESSIONS do
            local mode = random_mode(seed)
            local s = assert(session.new(mode, roster(mode.seats), seed))
            local initial, events = total_stacks(s), {}
            local driver = rng.new(seed * 31)
            for _ = 1, MAX_STEPS do
                local step_events, done
                s, step_events, done = random_play.step(s, driver)
                for _, event in ipairs(step_events) do
                    events[#events + 1] = event
                end
                if not session.current_hand(s) then
                    assert.are.equal(initial + injected(events) - raked(events), total_stacks(s), "seed " .. seed)
                end
                if done then
                    break
                end
            end
            if mode.kind == "tournament" then
                assert.is_true(s.over, "tournament " .. seed .. " did not finish")
            elseif mode.rebuy and mode.replace_busted then
                assert.is_false(s.over, "cash game " .. seed .. " ended")
            end
        end
    end)

    it("continues identically after a snapshot and restore, even in the middle of a hand", function()
        local mid_hand = 0
        for seed = 1, SESSIONS do
            local mode = random_mode(seed)
            local fresh = assert(session.new(mode, roster(mode.seats), seed))
            local _, _, length = run(fresh, rng.new(seed * 17), MAX_GAME_STEPS)
            local driver = rng.new(seed * 17)
            local s = run(fresh, driver, (seed * 37) % length)
            local restored = assert(session.restore(session.snapshot(s)))
            local twin_driver = rng.restore(driver:snapshot())
            local direct_state, direct_events = freeze.assert_unchanged(s, function()
                return run(s, driver, FORK_WINDOW)
            end)
            local forked_state, forked_events = run(restored, twin_driver, FORK_WINDOW)
            assert.are.same(direct_events, forked_events, "seed " .. seed)
            assert.are.same(direct_state, forked_state, "seed " .. seed)
            assert.is_true(#direct_events > 0, "seed " .. seed .. " forked after the game ended")
            mid_hand = mid_hand + (session.current_hand(s) and 1 or 0)
        end
        assert.is_true(mid_hand >= SESSIONS / 3, "only " .. mid_hand .. " forks landed inside a hand")
    end)
end)
