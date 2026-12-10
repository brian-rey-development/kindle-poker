local analyze = require("poker/coach/analyze")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")
local payouts = require("poker/career/payouts")
local random_play = require("support/random_play")
local rng = require("poker/core/rng")
local ladder = require("support/ladder")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local HERO = 1
local DECISIONS_BEFORE_FORK = 9
local HANDS_AFTER_FORK = 8
local TOURNAMENT_ENTRY = venues.get(ladder.TOURNAMENT).buy_in.min
local RICH = 20 * TOURNAMENT_ENTRY

local function logs_of_next_hands(run, policy, hands)
    local logs = {}
    for _ = 1, hands do
        play_env.play_hand(run, policy)
        logs[#logs + 1] = run.hand.log
        if run:is_over() or not run:next_hand() then break end
    end
    return logs
end

local function play_until_decision(run, policy, decisions)
    run:advance()
    local taken = 0
    while taken < decisions or not run:hero_turn() do
        if run:hand_finished() then
            assert(run:next_hand())
            run:advance()
        else
            assert(run:human_act(policy.choose(run:legal())))
            taken = taken + 1
            run:advance()
        end
    end
end

local function edited_career(backend, change)
    local doc = backend.load("career")
    change(doc)
    assert(backend.save("career", doc))
end

describe("resuming a table", function()
    it("restores the hand exactly and goes on identically to the table that never stopped", function()
        local backend = memory_storage.new()
        local g = play_env.new_game(backend)
        local run = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(21, "mixed")
        play_until_decision(run, policy, DECISIONS_BEFORE_FORK)
        local resumed_game = play_env.new_game(memory_storage.copy_of(backend))
        local resumed = assert(resumed_game:resume())
        assert.are.same(run.hand, resumed.hand)
        assert.are.same(run.session, resumed.session)
        local forked = policy:fork()
        local original_logs = logs_of_next_hands(run, policy, HANDS_AFTER_FORK)
        local resumed_logs = logs_of_next_hands(resumed, forked, HANDS_AFTER_FORK)
        assert.is_true(#original_logs >= 3)
        assert.are.same(original_logs, resumed_logs)
        assert.are.same(g:career(), resumed_game:career())
        assert.are.equal(#g:records(), #resumed_game:records())
    end)

    it("offers the table in progress with its venue, chips and hand", function()
        local backend = memory_storage.new()
        local g = play_env.new_game(backend)
        local run = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        play_env.play_hand(run, play_env.policy(2, "mixed"))
        run:next_hand()
        run:advance()
        local info = play_env.new_game(memory_storage.copy_of(backend)):resume_info()
        assert.are.equal(venues.get(ladder.HOME).name, info.venue_name)
        assert.are.equal(run.session.hand_number, info.hand_number)
        assert.are.equal(g:career().seated.chips, info.chips)
    end)

    it("writes at the hero's turn and at the end of a hand, never for a bot action", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy, before, turns = play_env.policy(3, "mixed"), backend.saves, 0
        run:advance()
        while not run:hand_finished() do
            turns = turns + 1
            assert(run:human_act(policy.choose(run:legal())))
            run:advance()
        end
        assert.are.equal(before + turns + 1, backend.saves)
    end)

    it("resumes at the last hero turn when the table stops while the bots are acting", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        run:advance()
        local at_turn = run.hand
        assert.is_true(run:hero_turn())
        assert(run:human_act({ type = "fold" }))
        local resumed = assert(play_env.new_game(memory_storage.copy_of(backend)):resume())
        assert.are.same(at_turn, resumed.hand)
    end)
end)

describe("damaged files", function()
    it("start a fresh career when the career file is garbage and keep playing", function()
        local backend = memory_storage.new({ career = "not lua {", history = "{", hall = "1", settings = "}" })
        local g = play_env.new_game(backend)
        assert.are.equal(20000, g:career().bankroll)
        assert.are.same({}, g:records())
        assert.are.same({}, g:hall_entries())
        assert.is_false(g:preferences().coach)
        assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
    end)

    it("return the chips of a table whose snapshot cannot be restored", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        play_env.play_hand(run, play_env.policy(4, "mixed"))
        local owned = run.game:career().bankroll + run.game:career().seated.chips
        edited_career(backend, function(doc) doc.table.snapshot.seats = "broken" end)
        local g = play_env.new_game(backend)
        local resumed, err = g:resume()
        assert.is_nil(resumed)
        assert.are.equal("table_lost", err.code)
        assert.are.equal(owned, g:career().bankroll)
        assert.is_nil(g:career().seated)
        assert.is_nil(g:resume_info())
    end)

    it("return the chips when the table is missing from a career that is seated", function()
        local backend = memory_storage.new()
        local g = play_env.new_game(backend)
        assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        edited_career(backend, function(doc) doc.table = nil end)
        local reloaded = play_env.new_game(backend)
        assert.are.equal(20000, reloaded:career().bankroll)
        assert.is_nil(reloaded:career().seated)
    end)

    it("return a tournament entry that was paid for a table that is gone", function()
        local backend = play_env.rich_backend(RICH, venues.get(ladder.TOURNAMENT).weekday)
        assert(play_env.new_game(backend):sit(ladder.TOURNAMENT, TOURNAMENT_ENTRY))
        edited_career(backend, function(doc) doc.table = nil end)
        local reloaded = play_env.new_game(backend)
        assert.are.equal(RICH, reloaded:career().bankroll)
    end)

    it("keep playing in memory when a save fails, and say so", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        backend.failing = true
        play_env.play_hand(run, play_env.policy(6, "mixed"))
        assert.is_not_nil(run.game.save_error)
        backend.failing = false
        assert(run:next_hand())
        run:advance()
        assert.is_nil(run.game.save_error)
    end)
end)

describe("what the coach may know", function()
    it("gives the same advice and the same review whatever profile the rivals have", function()
        local g = play_env.new_game(memory_storage.new())
        local run = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(8, "mixed")
        play_until_decision(run, policy, 12)
        local advice = run:advice()
        local record = assert(run.game:records()[1])
        for _, entry in ipairs(run.session.seats) do
            if entry.info and entry.info.profile_id then entry.info.profile_id = "maniac" end
        end
        assert.are.same(advice, run:advice())
        local review = analyze.review(record, HERO, rng.new(1), play_env.stepping_clock(), 10)
        for _, info in ipairs(record.roster) do
            if info.profile_id then info.profile_id = "rock" end
        end
        assert.are.same(review, analyze.review(record, HERO, rng.new(1), play_env.stepping_clock(), 10))
    end)
end)

describe("a tournament", function()
    it("ends with a placement, pays the prize and gives back nothing else", function()
        local venue = venues.get(ladder.TOURNAMENT)
        for seed = 1, 3 do
            local g = play_env.new_game(play_env.rich_backend(RICH, venues.get(ladder.TOURNAMENT).weekday))
            local run = assert(g:sit(venue.id, TOURNAMENT_ENTRY))
            local policy = play_env.policy(seed, "shove")
            while not run:is_over() do
                play_env.play_hand(run, policy)
                if not run:is_over() then assert(run:next_hand()) end
            end
            local last = g:close_table(run)
            local prize = payouts.prize(venue, last.placement)
            assert.is_true(last.placement >= 1 and last.placement <= venue.field)
            assert.are.equal(venue.field, last.players)
            assert.are.equal(RICH - TOURNAMENT_ENTRY + prize, g:career().bankroll)
            assert.is_nil(g:career().seated)
            assert.are.equal(prize, last.chips)
            assert.are.equal(last.placement == 1 and 1 or 0, #g:career().trophies)
        end
    end)
end)
