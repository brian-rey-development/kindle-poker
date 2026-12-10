local cards = require("poker/core/cards")
local clock = require("poker/core/clock")
local decide = require("poker/ai/decide")
local harness = require("core/engine/harness")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local ranges = require("poker/ai/ranges")
local rng = require("poker/core/rng")
local state = require("poker/core/engine/state")
local view = require("poker/core/engine/view")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local DEALS = 300
local SEEDS = 300
local STACK = 1000
local SIX = { 1, 2, 3, 4, 5, 6 }
local BETS = { [BET] = true, [RAISE] = true, [ALL_IN] = true }

local function roster_of(profile_id)
    local roster = {}
    for seat = 1, #SIX do
        roster[seat] = { seat = seat, profile_id = profile_id }
    end
    return roster
end

local function decision(st, profile_id, seed, level)
    local seat_view = view.for_seat(st, st.to_act, roster_of(profile_id))
    return decide.decide(seat_view, profiles.get(profile_id), level or "normal", rng.new(seed), clock.stepping())
end

local function random_deal(number, prelude)
    local seat_stacks = {}
    for _, seat in ipairs(SIX) do
        seat_stacks[seat] = { seat = seat, stack = STACK }
    end
    local deck = cards.shuffle(cards.deck(), rng.new(number))
    return (harness.play(state.new_hand(harness.config(), seat_stacks, 1, deck, number), prelude or {}))
end

local function preflop_mix(profile_id, prelude)
    local counts = { [FOLD] = 0, [CALL] = 0, [CHECK] = 0, [RAISE] = 0 }
    for number = 1, DEALS do
        local kind = decision(random_deal(number, prelude), profile_id, number).action.type
        kind = BETS[kind] and RAISE or kind
        counts[kind] = counts[kind] + 1
    end
    return counts
end

local function heads_up(holes, board, steps)
    local st = harness.hand({ stacks = { [1] = STACK, [2] = STACK }, holes = holes, board = board, button = 1 })
    return (harness.play(st, steps))
end

local function check_to(street_count)
    local steps = { "1 call", "2 check" }
    for _ = 1, street_count do
        steps[#steps + 1] = "2 check"
        steps[#steps + 1] = "1 check"
    end
    return steps
end

local function rates(st, profile_id, level)
    local seen = { [BET] = 0, [CALL] = 0, [FOLD] = 0, [CHECK] = 0 }
    for seed = 1, SEEDS do
        local kind = decision(st, profile_id, seed, level).action.type
        kind = BETS[kind] and (st.current_bet > 0 and RAISE or BET) or kind
        seen[kind] = (seen[kind] or 0) + 1
    end
    for kind, count in pairs(seen) do
        seen[kind] = count / SEEDS
    end
    return seen
end

local SET_HOLES, SET_BOARD = { [1] = "Ac Kd", [2] = "9c 9d" }, "9h 4s 2c Qd 6c"

local function set_spot(street_count, extra)
    local steps = check_to(street_count)
    for _, step in ipairs(extra or {}) do
        steps[#steps + 1] = step
    end
    return heads_up(SET_HOLES, SET_BOARD, steps)
end

describe("whale", function()
    it("limps into most pots instead of raising, and over-limps behind a limper", function()
        local first, behind = preflop_mix("whale"), preflop_mix("whale", { "4 call" })
        assert.is_true(first.call / DEALS > 0.3, "enters by limping")
        assert.is_true(first.call > 4 * first.raise, "rarely raises")
        assert.is_true(behind.call > 4 * behind.raise, "over-limps")
        assert.is_true(preflop_mix("tag").call < 0.1 * DEALS)
    end)

    it("now and then throws a pot-sized or bigger bet at a flop it missed", function()
        local st = heads_up({ [1] = "Ac Kd", [2] = "7c 2d" }, "Ah Ks Qs", { "1 call", "2 check" })
        local pot, big = 2 * st.config.big_blind, 0
        for seed = 1, SEEDS do
            local chosen = decision(st, "whale", seed, "hard").action
            big = big + (BETS[chosen.type] and (chosen.amount or math.huge) >= pot and 1 or 0)
        end
        assert.is_true(big / SEEDS > 0.05 and big / SEEDS < 0.3, "big bets " .. big)
    end)
end)

describe("nit", function()
    it("enters pots only with premium hands, and raises every one of them", function()
        local mix = preflop_mix("nit")
        assert.is_true(mix.raise + mix.call < 0.15 * DEALS)
        assert.are.equal(0, mix.call)
    end)

    it("gives up a pair against a bet far more often than a regular does", function()
        local steps = { "1 call", "2 check", "2 check", "1 bet 20" }
        local st = heads_up({ [1] = "Ac 3d", [2] = "Tc 9d" }, "Kh Ts 2c 5d 4h", steps)
        assert.is_true(rates(st, "nit").fold > rates(st, "tag").fold + 0.2)
    end)
end)

describe("trapper", function()
    it("checks a flopped set but bets the same hand on the river", function()
        local flop, river = rates(set_spot(0), "trapper", "hard"), rates(set_spot(2), "trapper", "hard")
        assert.is_true(flop.bet < 0.4, "flop bets " .. flop.bet)
        assert.is_true(river.bet > flop.bet + 0.4, "river bets " .. river.bet)
        assert.is_true(rates(set_spot(0), "tag", "hard").bet > 0.6, "a regular bets the set at once")
    end)

    it("only calls a flop bet with the set and raises the river bet", function()
        local flop = rates(set_spot(0, { "2 check", "1 bet 20" }), "trapper", "hard")
        local river = rates(set_spot(2, { "2 check", "1 bet 40" }), "trapper", "hard")
        assert.is_true(flop.call > 0.6 and flop.raise < 0.4, "flop " .. flop.call .. " " .. flop.raise)
        assert.is_true(river.raise > 0.5, "river raises " .. river.raise)
    end)
end)

describe("pro", function()
    it("reads opponent ranges at every difficulty and a regular does not on easy", function()
        local st = set_spot(0, { "2 check", "1 bet 20" })
        local real, calls = ranges.estimate, 0
        ranges.estimate = function(...)
            calls = calls + 1
            return real(...)
        end
        finally(function()
            ranges.estimate = real
        end)
        for seed = 1, 20 do
            decision(st, "pro", seed, "easy")
        end
        assert.is_true(calls >= 20)
        calls = 0
        for seed = 1, 20 do
            decision(st, "tag", seed, "easy")
        end
        assert.are.equal(0, calls)
    end)

    it("three-bets wider from the button than from under the gun, which a regular does not", function()
        local function reach(profile_id, position)
            local _, high = preflop.band(profiles.get(profile_id), position, #SIX, RAISE, 1, 3)
            return high
        end
        assert.is_true(reach("pro", "btn") > 1.5 * reach("pro", "utg"))
        assert.are.equal(reach("tag", "btn"), reach("tag", "utg"))
    end)
end)
