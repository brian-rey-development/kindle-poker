local analyze = require("poker/coach/analyze")
local calendar = require("poker/career/calendar")
local format = require("poker/ui/format")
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
        resumed:advance()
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

    it("writes a hero action at once without fsync, a finished hand with fsync, and no bot action", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(3, "mixed")
        run:advance()
        while not run:hand_finished() do
            local before, synced = backend.saves, backend.synced
            assert(run:human_act(policy.choose(run:legal())))
            assert.are.equal(before + 1, backend.saves)
            if run:hand_finished() then
                assert.are.equal(synced + 1, backend.synced)
            else
                assert.are.equal(synced, backend.synced)
                run:advance()
                assert.are.equal(before + (run:hand_finished() and 2 or 1), backend.saves)
            end
        end
    end)

    it("restores the last fsynced career when a power cut leaves the main file empty, missing or broken", function()
        for _, damage in ipairs({ "", false, "not lua {" }) do
            local backend = memory_storage.new()
            local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
            local synced_doc = backend.load("career")
            run:advance()
            assert(run:human_act({ type = "all_in" }))
            assert.are_not.same(synced_doc, backend.load("career"))
            backend.files.career = damage or nil
            local reopened = play_env.new_game(backend)
            assert.are.same(synced_doc, reopened.ledger.doc)
            assert.is_false(reopened:recovered_from_damage())
            assert.is_not_nil(reopened:resume_info())
        end
    end)

    it("keeps the hero action when the process dies before anything else is written", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        run:advance()
        assert(run:human_act({ type = "all_in" }))
        local actions_at_shove = #run.hand.log
        local resumed = assert(play_env.new_game(memory_storage.copy_of(backend)):resume())
        assert.is_false(resumed:hero_turn())
        assert.are.equal(actions_at_shove, #resumed.hand.log)
        assert.are.equal(0, resumed.hand.players[HERO].stack)
    end)

    it("keeps a hero action that closes a street, so the next card cannot change the decision", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(12, "mixed")
        play_until_decision(run, policy, 6)
        assert(run:human_act({ type = run:legal().check and "check" or "call" }))
        local resumed = assert(play_env.new_game(memory_storage.copy_of(backend)):resume())
        assert.are.same(run.hand.log, resumed.hand.log)
    end)

    it("deals the same next hand from the settled save, so the deal needs no write of its own", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(14, "mixed")
        for _ = 1, 4 do
            play_env.play_hand(run, policy)
            local settled = memory_storage.copy_of(backend)
            assert(run:next_hand())
            local resumed = assert(play_env.new_game(settled):resume())
            assert.are.same(run.hand, resumed.hand)
            assert.are.same(run.session, resumed.session)
        end
    end)

    it("stores the hero under a neutral marker and still reads a table saved under the old name Vos", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        assert.are.equal("hero", run.session.seats[HERO].info.name)
        run:advance()
        assert(run:flush())
        edited_career(backend, function(doc) doc.table.snapshot.seats[HERO].info.name = "Vos" end)
        local resumed = assert(play_env.new_game(backend):resume())
        assert.are.equal("Vos", resumed.session.seats[HERO].info.name)
        play_env.play_hand(resumed, play_env.cautious)
        assert(resumed:next_hand())
        local records = resumed.game:records()
        assert.is_true(#records > 0)
        for _, saved in ipairs(records) do
            assert.are.equal("You", format.seat_names(saved.roster, HERO, "You")[HERO])
        end
        local renamed = { { seat = HERO, name = "hero" }, { seat = 2, name = "Hugo Salas" } }
        assert.are.same(format.seat_names({ { seat = HERO, name = "Vos" }, renamed[2] }, HERO, "You"),
            format.seat_names(renamed, HERO, "You"))
    end)

    it("writes nothing on a flush when nothing changed", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        local before = backend.saves
        assert.is_true(run:flush())
        assert.are.equal(before, backend.saves)
    end)

    it("writes the bot moves once on a flush, so a restart shows the same table", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        run:advance()
        local before = backend.saves
        assert(run:flush())
        assert(run:flush())
        assert.are.equal(before + 1, backend.saves)
        local resumed = assert(play_env.new_game(memory_storage.copy_of(backend)):resume())
        assert.are.equal(#run.hand.log, #resumed.hand.log)
    end)

    it("keeps a shove that was made before the bots acted, so a kill cannot undo it", function()
        local backend = memory_storage.new()
        local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
        run:advance()
        assert.is_true(run:hero_turn())
        assert(run:human_act({ type = "all_in" }))
        assert(run:flush())
        local resumed = assert(play_env.new_game(memory_storage.copy_of(backend)):resume())
        assert.are.equal(0, resumed.hand.players[1].stack)
        assert.are.same(run.session, resumed.session)
        assert.is_false(resumed:hero_turn())
    end)
end)

describe("damaged files", function()
    it("start a fresh career when the career file is garbage and keep playing", function()
        local backend = memory_storage.new({
            career = "not lua {", history = "{", hall = "1", settings = "}",
        })
        local g = play_env.new_game(backend)
        assert.are.equal(20000, g:career().bankroll)
        assert.are.same({}, g:records())
        assert.are.same({}, g:hall_entries())
        assert.is_false(g:preferences().coach)
        assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        assert.is_true(g:recovered_from_damage())
        assert.are.equal("not lua {", backend.files.career_bad)
    end)

    it("keep a career that parses but is invalid as career_bad before a fresh one replaces it", function()
        local backend = play_env.backend(20000)
        local doc = assert(backend.load("career"))
        doc.career.reputation = -3
        assert(backend.save("career", doc))
        local g = play_env.new_game(backend)
        assert.are.equal(0, g:career().reputation)
        assert.is_true(g:recovered_from_damage())
        assert.are.same(doc, backend.load("career_bad"))
    end)

    it("do not call a missing career damaged", function()
        local backend = memory_storage.new()
        local g = play_env.new_game(backend)
        assert.is_false(g:recovered_from_damage())
        assert.is_nil(backend.files.career_bad)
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

    it("refuse to open, close or rest at a table when the save fails, and keep the money where it was", function()
        local backend = memory_storage.new()
        local g = play_env.new_game(backend)
        backend.failing = true
        local run, err = g:sit(ladder.HOME, ladder.HOME_BUY_IN)
        assert.is_nil(run)
        assert.are.equal("write_failed", err.code)
        assert.are.equal(20000, g:career().bankroll)
        assert.is_nil(g:career().seated)
        assert.is_nil(g:resume_info())
        local rested, rest_err = g:rest()
        assert.is_nil(rested)
        assert.are.equal("write_failed", rest_err.code)
        assert.are.equal(1, g:career().day)
        backend.failing = false
        local seated = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        backend.failing = true
        local last, close_err = g:close_table(seated)
        assert.is_nil(last)
        assert.are.equal("write_failed", close_err.code)
        assert.is_not_nil(g:career().seated)
        backend.failing = false
        assert(g:close_table(seated))
        assert.is_nil(g:career().seated)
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
            play_env.play_out(run, policy)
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

    it("passes the day on recovery like a normal close, so the entry cannot be bought twice in one day", function()
        local venue = venues.get(ladder.TOURNAMENT)
        local backend = play_env.rich_backend(RICH, venue.weekday)
        local g = play_env.new_game(backend)
        local run = assert(g:sit(venue.id, TOURNAMENT_ENTRY))
        play_env.play_out(run, play_env.policy(1, "shove"))
        local recovered = play_env.new_game(memory_storage.copy_of(backend))
        assert(g:close_table(run))
        assert.are.equal(g:career().day, recovered:career().day)
        assert.are.equal(calendar.is_open(venue, g:career().day), calendar.is_open(venue, recovered:career().day))
        assert.is_false(calendar.is_open(venue, recovered:career().day))
    end)

    it("ends the career of a player who busted and was killed before the table closed", function()
        local venue = venues.get(ladder.TOURNAMENT)
        local backend = play_env.backend(venue.buy_in.min + 5, false, venue.weekday)
        edited_career(backend, function(doc) doc.career.unlocked_venues[venue.id] = true end)
        local run = assert(play_env.new_game(backend):sit(venue.id, venue.buy_in.min))
        play_env.play_out(run, play_env.cautious)
        local reopened = play_env.new_game(memory_storage.copy_of(backend))
        assert.is_true(reopened:is_over())
        assert.is_nil(reopened:resume_info())
        assert.are.equal(1, #reopened:hall_entries())
        local last = reopened:last_session()
        assert.are.equal(venue.id, last.venue_id)
        assert.is_true(last.placement >= 1 and last.placement <= venue.field)
        assert.is_true(#reopened:records() > 0)
    end)
end)
