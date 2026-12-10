local harness = require("core/engine/harness")
local session = require("poker/core/engine/session")
local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")

local BOARD = "2c 7d 9h Js 4c"

local function roster(count)
    local list = { { seat = 1, name = "Vos" } }
    for seat = 2, count do
        list[seat] = { seat = seat, name = "Bot " .. seat, profile_id = "tag", character_id = "ch_" .. seat,
            difficulty = "normal" }
    end
    return list
end

local function tweak(s, change)
    local t = session.snapshot(s)
    change(t)
    return assert(session.restore(t))
end

local function with_stacks(s, stacks)
    return tweak(s, function(t)
        for seat, stack in pairs(stacks) do
            t.seats[seat].stack = stack
        end
    end)
end

local function tournament_session(seats, seed, opts)
    local mode = assert(tournament.config(opts or { seats = seats, starting_stack = 1000 }))
    return assert(session.new(mode, roster(seats), seed or 1))
end

local function played(s, stacks, holes, steps, button)
    local hand = harness.hand({
        stacks = stacks,
        holes = holes,
        board = BOARD,
        button = button or 1,
        config = { seats = s.mode.seats },
    })
    hand = harness.play(hand, steps)
    return session.with_hand(s, hand), hand
end

local function of_type(events, event_type)
    return harness.of_type(events, event_type)
end

describe("session creation", function()
    it("rejects rosters outside the table", function()
        local mode = assert(tournament.config({ seats = 3 }))
        local s, err = session.new(mode, { { seat = 1, name = "Vos" }, { seat = 5, name = "Bot" } }, 1)
        assert.is_nil(s)
        assert.are.equal("invalid_roster", err.code)
    end)

    it("seats the human at the exported human seat", function()
        local s = tournament_session(3, 5)
        assert.are.equal("Vos", s.seats[session.HUMAN_SEAT].info.name)
        assert.is_nil(s.seats[session.HUMAN_SEAT].info.profile_id)
    end)

    it("starts every seat with the starting stack and gives the same table for the same seed", function()
        local a, b = tournament_session(4, 99), tournament_session(4, 99)
        assert.are.same(a, b)
        assert.are.equal(1000, a.seats[3].stack)
        local _, first = session.start_hand(a)
        local _, second = session.start_hand(b)
        assert.are.same(first, second)
    end)

    it("keeps the dealing and bot generators independent", function()
        local s = tournament_session(3, 5)
        local deal, bots = session.rng(s, "deal"), session.rng(s, "bots")
        assert.are_not.equal(deal:next_u32(), bots:next_u32())
        local generator = session.rng(s, "bots")
        generator:next_u32()
        local advanced = session.with_rng(s, "bots", generator)
        assert.are.same(s.rngs.deal, advanced.rngs.deal)
        assert.are_not.same(s.rngs.bots, advanced.rngs.bots)
    end)

    it("restores a snapshot saved while a third generator still existed", function()
        local snapshot = session.snapshot(tournament_session(3, 5))
        snapshot.rngs.coach = { 1, 2, 3, 4 }
        local restored = assert(session.restore(snapshot))
        assert.are.same({ 1, 2, 3, 4 }, restored.rngs.coach)
    end)
end)

describe("session.start_hand", function()
    it("moves the button to the next seat that still has chips", function()
        local s = tweak(tournament_session(4, 3), function(t)
            t.button = 2
            t.seats[3].status, t.seats[3].stack = "out", 0
        end)
        local _, hand = session.start_hand(s)
        assert.are.equal(4, hand.button)
        local wrapped = tweak(s, function(t)
            t.button = 4
        end)
        local _, next_hand = session.start_hand(wrapped)
        assert.are.equal(1, next_hand.button)
    end)

    it("refuses to start while a hand is running, after game over or without the human", function()
        local s = tournament_session(3, 1)
        local started = session.start_hand(s)
        local _, err = session.start_hand(started)
        assert.are.equal("hand_in_progress", err.code)
        local _, over = session.start_hand(tweak(s, function(t) t.over = true end))
        assert.are.equal("game_over", over.code)
        local _, out = session.start_hand(tweak(s, function(t) t.seats[1].status = "out" end))
        assert.are.equal("human_out", out.code)
    end)

    it("keeps the running hand inside the session", function()
        local s, hand = session.start_hand(tournament_session(3, 2))
        assert.are.equal(hand, session.current_hand(s))
        assert.are.equal(1, s.hand_number)
    end)
end)

describe("tournament elimination", function()
    local holes = { [1] = "Ah Ad", [2] = "Kh Kd", [3] = "Qh Qd" }

    it("places players who bust together by their starting stacks and crowns the last one", function()
        local s = with_stacks(tournament_session(3, 4), { [1] = 2000, [2] = 300, [3] = 700 })
        local ready = played(s, { [1] = 2000, [2] = 300, [3] = 700 }, holes, { "1 all_in", "2 all_in", "3 all_in" })
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        local out = of_type(events, "eliminated")
        assert.are.same({ 2, 3, 3, 2 }, { out[1].seat, out[1].placement, out[2].seat, out[2].placement })
        local over = of_type(events, "game_over")[1]
        assert.are.same({ 1, 1 }, { over.placement, over.winner_seat })
        assert.is_true(finished.over)
        assert.are.equal(3000, finished.seats[1].stack)
        assert.is_nil(session.current_hand(finished))
    end)

    it("ends the game for the human with their placement while others keep playing", function()
        local s = with_stacks(tournament_session(4, 4), { [1] = 300 })
        local ready = played(s, { [1] = 300, [2] = 1000, [3] = 1000, [4] = 1000 },
            { [1] = "Kh Kd", [2] = "Ah Ad", [3] = "Qh Qd", [4] = "Jh Jd" },
            { "3 fold", "4 fold", "1 all_in", "2 call" }, 4)
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        local over = of_type(events, "game_over")[1]
        assert.are.same({ 4, nil }, { over.placement, over.winner_seat })
        assert.are.equal("out", finished.seats[1].status)
        assert.is_true(finished.over)
    end)

    it("counts the players still alive at other tables when the human busts", function()
        local s = with_stacks(tournament_session(4, 4), { [1] = 300 })
        local ready = played(s, { [1] = 300, [2] = 1000, [3] = 1000, [4] = 1000 },
            { [1] = "Kh Kd", [2] = "Ah Ad", [3] = "Qh Qd", [4] = "Jh Jd" },
            { "3 fold", "4 fold", "1 all_in", "2 call" }, 4)
        local _, events = session.finish_hand(ready, session.current_hand(ready), { elsewhere = 10 })
        assert.are.equal(14, of_type(events, "game_over")[1].placement)
    end)

    it("does not crown the last player at the table while others wait elsewhere, and opens their seats", function()
        local mode = assert(tournament.config({ seats = 3, starting_stack = 1000 }))
        mode.replace_busted = true
        local s = with_stacks(assert(session.new(mode, roster(3), 4)), { [1] = 2000, [2] = 300, [3] = 700 })
        local ready = played(s, { [1] = 2000, [2] = 300, [3] = 700 }, holes, { "1 all_in", "2 all_in", "3 all_in" })
        local finished, events = session.finish_hand(ready, session.current_hand(ready), { elsewhere = 4 })
        assert.are.equal(0, #of_type(events, "game_over"))
        assert.are.equal(2, #of_type(events, "seat_opened"))
        local out = of_type(events, "eliminated")
        assert.are.same({ 2, 7, 3, 6 }, { out[1].seat, out[1].placement, out[2].seat, out[2].placement })
        assert.is_false(finished.over)
        local again, last = session.finish_hand(ready, session.current_hand(ready), { elsewhere = 0 })
        assert.is_true(again.over)
        assert.are.equal(1, of_type(last, "game_over")[1].placement)
    end)

    it("raises the blinds after the configured number of hands", function()
        local mode = assert(tournament.config({ seats = 4, starting_stack = 1000, hands_per_level = 2 }))
        local s = assert(session.new(mode, roster(4), 11))
        local stacks = { [1] = 1000, [2] = 1000, [3] = 1000, [4] = 1000 }
        local four_holes = { [1] = "Ah Ad", [2] = "Kh Kd", [3] = "Qh Qd", [4] = "Jh Jd" }
        local fold_around = { "3 fold", "4 fold", "1 fold" }
        local ready = played(s, stacks, four_holes, fold_around, 4)
        local after_first, first_events = session.finish_hand(ready, session.current_hand(ready))
        assert.are.equal(0, #of_type(first_events, "level_up"))
        ready = played(after_first, stacks, four_holes, fold_around, 4)
        local after_second, second_events = session.finish_hand(ready, session.current_hand(ready))
        local up = of_type(second_events, "level_up")[1]
        assert.are.same({ 2, 15, 30, 0 }, { up.level, up.small_blind, up.big_blind, up.ante })
        local _, hand = session.start_hand(after_second)
        assert.are.equal(30, hand.config.big_blind)
    end)
end)

describe("cash tables", function()
    local holes = { [1] = "Ah Ad", [2] = "Kh Kd", [3] = "Qh Qd" }
    local steps = { "1 call", "2 all_in", "3 fold", "1 call" }

    local function cash_session(opts)
        local mode = assert(cash.config(opts))
        return assert(session.new(mode, roster(3), 8))
    end

    it("opens the seat of a busted bot and seats a replacement", function()
        local s = with_stacks(cash_session({ seats = 3, starting_stack = 1000 }), { [2] = 300 })
        local ready = played(s, { [1] = 1000, [2] = 300, [3] = 1000 }, holes, steps)
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        assert.are.same({ "eliminated", "seat_opened" }, { events[1].type, events[2].type })
        assert.is_nil(events[1].placement)
        assert.are.equal("open", finished.seats[2].status)
        local seated, seat_events = session.seat(finished, { seat = 2, name = "Nuevo" }, 1000)
        assert.are.same({ type = "seated", seat = 2, seat_info = { seat = 2, name = "Nuevo" }, stack = 1000 },
            seat_events[1])
        assert.are.equal("active", seated.seats[2].status)
        local _, err = session.seat(seated, { seat = 2, name = "Otro" }, 1000)
        assert.are.equal("seat_not_open", err.code)
    end)

    it("keeps a heads-up cash game going when the only bot busts and gets replaced", function()
        local mode = assert(cash.config({ seats = 2, starting_stack = 1000 }))
        local s = with_stacks(assert(session.new(mode, roster(2), 8)), { [2] = 300 })
        local ready = played(s, { [1] = 1000, [2] = 300 }, { [1] = "Ah Ad", [2] = "Kh Kd" },
            { "1 all_in", "2 call" })
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        assert.are.equal(1, #of_type(events, "seat_opened"))
        assert.are.equal(0, #of_type(events, "game_over"))
        assert.is_false(finished.over)
    end)

    it("keeps the chips of a player who sits down while a hand is running", function()
        local mode = assert(cash.config({ seats = 3, starting_stack = 1000 }))
        local s = assert(session.new(mode, roster(2), 8))
        local running = played(s, { [1] = 1000, [2] = 1000 }, { [1] = "Ah Ad", [2] = "Kh Kd" }, { "1 raise 30" })
        local seated = assert(session.seat(running, { seat = 3, name = "Nuevo" }, 700))
        local hand = harness.act(session.current_hand(seated), 2, { type = "fold" })
        local finished, events = session.finish_hand(session.with_hand(seated, hand), hand)
        assert.are.equal(0, #of_type(events, "eliminated"))
        assert.are.same({ "active", 700 }, { finished.seats[3].status, finished.seats[3].stack })
        assert.are.equal(1010, finished.seats[1].stack)
    end)

    it("lets a busted human rebuy only when the table allows it", function()
        local s = with_stacks(cash_session({ seats = 3, starting_stack = 1000 }), { [1] = 300 })
        local ready = played(s, { [1] = 300, [2] = 1000, [3] = 1000 },
            { [1] = "Kh Kd", [2] = "Ah Ad", [3] = "Qh Qd" }, { "1 all_in", "2 call", "3 fold" })
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        assert.are.equal(0, #of_type(events, "game_over"))
        local _, blocked = session.start_hand(finished)
        assert.are.equal("human_out", blocked.code)
        local back, rebuy_events = session.rebuy(finished, 1)
        assert.are.same({ { type = "rebought", seat = 1, amount = 1000 } }, rebuy_events)
        assert.are.equal("active", back.seats[1].status)
        local _, not_busted = session.rebuy(back, 1)
        assert.are.equal("not_busted", not_busted.code)
    end)

    it("ends the game when the human busts at a table without rebuys", function()
        local s = with_stacks(cash_session({ seats = 3, starting_stack = 1000, rebuy = false }), { [1] = 300 })
        local ready = played(s, { [1] = 300, [2] = 1000, [3] = 1000 },
            { [1] = "Kh Kd", [2] = "Ah Ad", [3] = "Qh Qd" }, { "1 all_in", "2 call", "3 fold" })
        local finished, events = session.finish_hand(ready, session.current_hand(ready))
        assert.is_true(finished.over)
        assert.are.equal(1, #of_type(events, "game_over"))
        local _, err = session.rebuy(finished, 1)
        assert.are.equal("game_over", err.code)
    end)

    it("refuses rebuys in a tournament", function()
        local _, err = session.rebuy(tournament_session(3, 1), 1)
        assert.are.equal("rebuy_disabled", err.code)
    end)
end)

describe("session snapshots", function()
    local function assert_plain(value)
        assert.are_not.equal("function", type(value))
        if type(value) == "table" then
            assert.is_nil(getmetatable(value))
            for _, inner in pairs(value) do
                assert_plain(inner)
            end
        end
    end

    it("holds plain data that is independent of the live session, hand included", function()
        local s = session.start_hand(tournament_session(4, 6))
        local t = session.snapshot(s)
        assert_plain(t)
        assert.are.same(s, t)
        t.seats[1].stack = 1
        assert.are.equal(1000, s.seats[1].stack)
    end)

    it("restores to an equal session and rejects damaged data", function()
        local s = session.start_hand(tournament_session(4, 6))
        assert.are.same(s, session.restore(session.snapshot(s)))
        for _, broken in ipairs({ "x", {}, { version = 99 }, { version = 1, mode = {} } }) do
            local restored, err = session.restore(broken)
            assert.is_nil(restored)
            assert.are.equal("invalid_snapshot", err.code)
        end
    end)
end)
