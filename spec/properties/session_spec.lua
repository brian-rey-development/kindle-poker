local cash = require("poker/modes/cash")
local freeze = require("support/freeze")
local gen = require("support/gen")
local session = require("poker/core/engine/session")
local tournament = require("poker/modes/tournament")

local STEP_LIMIT = 1500
local MAX_SEATS = 6
local HUMAN = 1

local function roster(count)
    local list = {}
    for seat = 1, count do
        list[seat] = { seat = seat, name = "Seat " .. seat, profile_id = seat > 1 and "tag" or nil }
    end
    return list
end

local function random_mode(r)
    local seats = gen.int(r, 3, MAX_SEATS)
    if gen.chance(r, 40) then
        return assert(tournament.config({ seats = seats, starting_stack = gen.int(r, 200, 3000), hands_per_level = 2 }))
    end
    local level = gen.blind_level(r)
    return assert(cash.config({
        seats = seats, starting_stack = gen.int(r, 2, 120) * level.big_blind, small_blind = level.small_blind,
        big_blind = level.big_blind, ante = level.ante, rebuy = gen.chance(r, 60), replace_busted = gen.chance(r, 60),
        rake = gen.chance(r, 30) and { percent = gen.int(r, 1, 10), cap = gen.int(r, 1, 100) } or nil,
    }))
end

local function open_seat(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == "open" then
            return entry.seat
        end
    end
end

local function total_stacks(s)
    local sum = 0
    for _, entry in ipairs(s.seats) do
        sum = sum + entry.stack
    end
    return sum
end

local function reducer_step(s, r)
    local reducer, actions = require("poker/core/engine/reducer"), require("poker/core/engine/actions")
    local hand = session.current_hand(s)
    if reducer.is_over(hand) then
        local finished, events = assert(session.finish_hand(s, hand))
        return finished, events, hand
    end
    local next_hand, events = assert(reducer.apply(hand, hand.to_act, gen.legal_action(actions.legal(hand), r)))
    return session.with_hand(s, next_hand), events
end

-- One atomic move of a whole game. The third result is the hand that just ended, if one did.
local function advance(s, r)
    if session.current_hand(s) then
        return reducer_step(s, r)
    end
    local seat = open_seat(s)
    if seat then
        local info = { seat = seat, name = "Bot " .. seat, profile_id = "tag", character_id = "ch_" .. seat }
        return assert(session.seat(s, info, s.mode.starting_stack))
    end
    if s.seats[HUMAN].status == "out" then
        return assert(session.rebuy(s, HUMAN))
    end
    local started, _, events = assert(session.start_hand(s))
    return started, events
end

local function seat_with(s, status)
    for _, entry in ipairs(s.seats) do
        if entry.status == status then
            return entry.seat
        end
    end
end

local function rebuy_code(s)
    if s.over then
        return "game_over"
    end
    return s.mode.rebuy and "not_busted" or "rebuy_disabled"
end

local function refused_operations(s)
    local list = {}
    local active, open = seat_with(s, "active"), seat_with(s, "open")
    if active then
        list[#list + 1] = { "rebuy an active seat", rebuy_code(s), function() return session.rebuy(s, active) end }
        list[#list + 1] = { "seat on an occupied seat", "seat_not_open",
            function() return session.seat(s, { seat = active, name = "x" }, 100) end }
    end
    if open then
        list[#list + 1] = { "seat with a fractional stack", "invalid_stack",
            function() return session.seat(s, { seat = open, name = "x" }, 0.5) end }
        list[#list + 1] = { "seat with no chips", "invalid_stack",
            function() return session.seat(s, { seat = open, name = "x" }, 0) end }
    end
    return list
end

local function injected(events)
    local sum = 0
    for _, event in ipairs(events) do
        sum = sum + (event.type == "rebought" and event.amount or 0) + (event.type == "seated" and event.stack or 0)
    end
    return sum
end

local function raked(hand)
    local sum = 0
    for _, event in ipairs(hand and hand.log or {}) do
        sum = sum + (event.type == "rake_taken" and event.amount or 0)
    end
    return sum
end

local function play(seed, r)
    local mode = random_mode(r)
    local s = assert(session.new(mode, roster(mode.seats), seed))
    local log = {}
    for _ = 1, STEP_LIMIT do
        local events, ended
        s, events, ended = advance(s, r)
        log[#log + 1] = { events = events, injected = injected(events), raked = raked(ended), total = total_stacks(s),
            between_hands = session.current_hand(s) == nil }
        if s.over then
            break
        end
    end
    return s, log, mode
end

describe("session properties", function()
    it("conserves chips between hands once rebuys, new seats and rake are counted", function()
        gen.property("session chip conservation", { cases = 60 }, function(r, ctx)
            local mode = random_mode(r)
            local s = assert(session.new(mode, roster(mode.seats), ctx.seed))
            local expected = total_stacks(s)
            ctx.case = function()
                return gen.inspect({ kind = mode.kind, seats = mode.seats, stack = mode.starting_stack,
                    rebuy = mode.rebuy, replace = mode.replace_busted, rake = mode.rake })
            end
            for _ = 1, STEP_LIMIT do
                local events, ended
                s, events, ended = advance(s, r)
                expected = expected + injected(events) - raked(ended)
                if not session.current_hand(s) then
                    assert.are.equal(expected, total_stacks(s))
                end
                if s.over then
                    break
                end
            end
            if mode.kind == "tournament" then
                assert.is_true(s.over, "a tournament did not finish")
            end
        end)
    end)

    it("plays the same game from the same seed and the same driver", function()
        gen.property("session replay determinism", { cases = 25 }, function(r, ctx)
            local twin_seed = gen.int(r, 1, 100000)
            local first, log = play(ctx.seed, gen.rng(twin_seed, "driver"))
            local second, second_log = play(ctx.seed, gen.rng(twin_seed, "driver"))
            ctx.case = "driver seed " .. twin_seed
            assert.are.same(log, second_log)
            assert.are.same(first, second)
        end)
    end)

    it("snapshots to an independent copy that restores to the same session", function()
        gen.property("snapshot and restore", { cases = 80 }, function(r, ctx)
            local mode = random_mode(r)
            local s = assert(session.new(mode, roster(mode.seats), ctx.seed))
            for _ = 1, gen.int(r, 0, 120) do
                if s.over then
                    break
                end
                s = advance(s, r)
            end
            ctx.case = "after some steps of a " .. mode.kind .. " game"
            local snapshot = freeze.assert_unchanged(s, function()
                return session.snapshot(s)
            end)
            assert.are.same(s, snapshot)
            assert.are.same(s, assert(session.restore(snapshot)))
            freeze.assert_unchanged(s, function()
                snapshot.seats[1].stack = -1
                snapshot.rngs.deal[1] = 0
            end)
        end)
    end)

    it("refuses a damaged snapshot with a code and never throws", function()
        gen.property("restore rejects damage", {}, function(r, ctx)
            local mode = random_mode(r)
            local snapshot = session.snapshot(assert(session.new(mode, roster(mode.seats), ctx.seed)))
            local damages = {
                function(t) t.version = nil end,
                function(t) t.version = t.version + 1 end,
                function(t) t.mode = "cash" end,
                function(t) t.seats = {} end,
                function(t) t.seats = nil end,
                function(t) t.rngs.bots = { 1, 2 } end,
                function(t) t.rngs = nil end,
                function(t) t.moods = { [1] = 2 } end,
                function(t) t.moods = "hot" end,
            }
            local damage = gen.int(r, 1, #damages)
            ctx.case = "damage number " .. damage
            damages[damage](snapshot)
            local ok, restored, err = pcall(session.restore, snapshot)
            assert.is_true(ok, "restore threw: " .. tostring(restored))
            assert.is_nil(restored)
            assert.are.equal("invalid_snapshot", err.code)
        end)
    end)

    it("refuses operations that do not apply with a code and keeps the session as it was", function()
        gen.property("refused session operations", { cases = 120 }, function(r, ctx)
            local mode = random_mode(r)
            local s = assert(session.new(mode, roster(mode.seats), ctx.seed))
            for _ = 1, gen.int(r, 0, 60) do
                if s.over then
                    break
                end
                s = advance(s, r)
            end
            local attempts = refused_operations(s)
            local hand = session.current_hand(s)
            if hand and hand.to_act then
                attempts[#attempts + 1] = { "finish a hand that is not over", "hand_not_over",
                    function() return session.finish_hand(s, hand) end }
            end
            freeze.assert_unchanged(s, function()
                for _, attempt in ipairs(attempts) do
                    ctx.case = attempt[1]
                    local result, err = attempt[3]()
                    assert.is_nil(result)
                    assert.are.equal(attempt[2], err.code)
                end
                if session.current_hand(s) then
                    local again, err = session.start_hand(s)
                    assert.is_nil(again)
                    assert.are.equal("hand_in_progress", err.code)
                end
                if s.over then
                    local again, err = session.start_hand(s)
                    assert.is_nil(again)
                    assert.are.equal("game_over", err.code)
                end
            end)
        end)
    end)

    it("ranks the players of a tournament once each and ends with one winner", function()
        gen.property("tournament placements", { cases = 40 }, function(r, ctx)
            local seats = gen.int(r, 3, MAX_SEATS)
            local mode = assert(tournament.config({ seats = seats, starting_stack = gen.int(r, 200, 2000),
                hands_per_level = 2 }))
            local s = assert(session.new(mode, roster(seats), ctx.seed))
            local placements, over, expected = {}, nil, total_stacks(s)
            for _ = 1, STEP_LIMIT do
                local events
                s, events = advance(s, r)
                for _, event in ipairs(events) do
                    placements[#placements + 1] = event.type == "eliminated" and event.placement or nil
                    over = event.type == "game_over" and event or over
                end
                if not session.current_hand(s) then
                    assert.are.equal(expected, total_stacks(s))
                end
                if s.over then
                    break
                end
            end
            ctx.case = "placements " .. gen.inspect(placements)
            assert.is_truthy(over, "the tournament did not end")
            local seen = {}
            for _, place in ipairs(placements) do
                assert.is_nil(seen[place], "place " .. place .. " was given twice")
                assert.is_true(place >= 2 and place <= seats)
                seen[place] = true
            end
            if over.placement == 1 then
                assert.are.equal(seats - 1, #placements)
            else
                assert.is_true(seen[over.placement], "the human placement is not one that was handed out")
            end
        end)
    end)
end)
