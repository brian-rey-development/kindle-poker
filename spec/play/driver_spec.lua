local actions = require("poker/core/engine/actions")
local cash = require("poker/modes/cash")
local clocks = require("poker/core/clock")
local driver = require("poker/play/driver")
local freeze = require("support/freeze")
local play_env = require("support/play_env")
local profiles = require("poker/ai/profiles")
local random_play = require("support/random_play")
local reducer = require("poker/core/engine/reducer")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")

random_play.install_evaluator()

local HUMAN = 1
local HANDS_PER_TABLE = 25
local SMALL_BLIND, BIG_BLIND = 5, 10
local STACK_BIG_BLINDS = 100
local PROFILE_IDS = profiles.ids()
local LEVELS = { "easy", "normal", "hard" }

local function roster(count)
    local list = { { seat = HUMAN, name = "Hero" } }
    for seat = 2, count do
        list[seat] = {
            seat = seat, name = "Bot " .. seat, profile_id = PROFILE_IDS[seat % #PROFILE_IDS + 1],
            difficulty = LEVELS[seat % #LEVELS + 1],
        }
    end
    return list
end

local function new_session(count, seed)
    local mode = assert(cash.config({
        seats = count, small_blind = SMALL_BLIND, big_blind = BIG_BLIND, starting_stack = STACK_BIG_BLINDS * BIG_BLIND,
    }))
    return assert(session.new(mode, roster(count), seed))
end

local function refill(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == "open" then
            local info = { seat = entry.seat, name = "New " .. entry.seat, profile_id = "tag" }
            s = assert(session.seat(s, info, s.mode.starting_stack))
        end
    end
    return s
end

local function assert_bot_events(events)
    for _, event in ipairs(events) do
        if event.type == "acted" then
            assert.are_not.equal(HUMAN, event.seat)
            assert.is_string(event.reason.note_key)
        end
    end
end

local function human_turn(s, generator)
    local hand = session.current_hand(s)
    local action = random_play.random_action(actions.legal(hand), generator)
    return assert(driver.human_act(s, action))
end

local function play_hand(s, generator)
    local started = assert(session.start_hand(refill(s)))
    local chips = random_play.chips_on_table(session.current_hand(started))
    local events
    s, events = driver.advance(started, play_env.bot_deps())
    assert_bot_events(events)
    while not reducer.is_over(session.current_hand(s)) do
        assert.are.equal(HUMAN, session.current_hand(s).to_act)
        s = human_turn(s, generator)
        s, events = driver.advance(s, play_env.bot_deps())
        assert_bot_events(events)
    end
    assert.are.equal(chips, random_play.sum_stacks(session.current_hand(s)))
    return (session.finish_hand(s, session.current_hand(s)))
end

local function run_table(count, seed)
    local generator, s = rng.new(seed), new_session(count, seed)
    for _ = 1, HANDS_PER_TABLE do
        if s.over then
            break
        end
        s = play_hand(s, generator)
    end
    return s
end

local function until_human_to_act(s, generator)
    local started = assert(session.start_hand(refill(s)))
    local advanced = driver.advance(started, play_env.bot_deps())
    if reducer.is_over(session.current_hand(advanced)) then
        return until_human_to_act(session.finish_hand(advanced, session.current_hand(advanced)), generator)
    end
    return advanced
end

describe("driver", function()
    for count = 2, 6 do
        it("plays whole hands with the human at a table of " .. count, function()
            run_table(count, 100 + count)
        end)
    end

    it("leaves the session alone when the human is already due to act", function()
        local s = until_human_to_act(new_session(4, 7), rng.new(7))
        local after, events = driver.advance(s, play_env.bot_deps())
        assert.are.equal(s, after)
        assert.are.same({}, events)
    end)

    it("rejects an illegal amount on the human's turn without touching the session", function()
        local waiting = until_human_to_act(new_session(4, 12), rng.new(1))
        local legal = actions.legal(session.current_hand(waiting))
        freeze.assert_unchanged(waiting, function()
            local too_much = (legal.raise or legal.bet).max + 1
            local after, err = driver.human_act(waiting, { type = "raise", amount = too_much })
            assert.is_nil(after)
            assert.are.equal("invalid_amount", err.code)
        end)
    end)

    it("refuses to act for the human while a bot is due to act", function()
        local started
        for seed = 1, 20 do
            started = assert(session.start_hand(new_session(4, seed)))
            if session.current_hand(started).to_act ~= HUMAN then
                break
            end
        end
        assert.are_not.equal(HUMAN, session.current_hand(started).to_act)
        local after, err = driver.human_act(started, { type = "fold" })
        assert.is_nil(after)
        assert.are.equal("not_your_turn", err.code)
    end)

    it("produces the same hands for the same seed", function()
        local first, second = run_table(5, 31), run_table(5, 31)
        assert.is_true(freeze.deep_equal(session.snapshot(first), session.snapshot(second)))
    end)

    it("continues a restored snapshot exactly like the original, mid-hand", function()
        local generator, s, compared = rng.new(3), new_session(6, 3), 0
        for _ = 1, HANDS_PER_TABLE do
            if s.over then
                break
            end
            s = until_human_to_act(s, generator)
            s = human_turn(s, generator)
            local restored = assert(session.restore(session.snapshot(s)))
            local original_after, original_events = driver.advance(s, play_env.bot_deps())
            local restored_after, restored_events = driver.advance(restored, play_env.bot_deps())
            assert.is_true(freeze.deep_equal(original_events, restored_events))
            assert.is_true(freeze.deep_equal(session.snapshot(original_after), session.snapshot(restored_after)))
            compared = compared + #original_events
            s = original_after
            while not reducer.is_over(session.current_hand(s)) do
                s = driver.advance(human_turn(s, generator), play_env.bot_deps())
            end
            s = session.finish_hand(s, session.current_hand(s))
        end
        assert.is_true(compared > 0)
    end)

    it("honours a caller clock and budget", function()
        local clock = clocks.stepping()
        local s = until_human_to_act(new_session(6, 21), rng.new(21))
        s = human_turn(s, rng.new(21))
        local _, events = driver.advance(s, { clock = clock, budget_ms = 4 })
        assert_bot_events(events)
        assert.is_true(clock.now_ms() > 1)
    end)
end)
