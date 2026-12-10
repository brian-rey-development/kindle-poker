local actions = require("poker/core/engine/actions")
local clock = require("support/clock")
local decide = require("poker/ai/decide")
local freeze = require("support/freeze")
local harness = require("core/engine/harness")
local i18n = require("poker/i18n/init")
local profiles = require("poker/ai/profiles")
local random_play = require("support/random_play")
local reducer = require("poker/core/engine/reducer")
local rng = require("poker/core/rng")
local state = require("poker/core/engine/state")
local view = require("poker/core/engine/view")

local RANDOM_HANDS = 800
local DEADLINE_MS = 25
local LEVELS = { "easy", "normal", "hard" }
local LINES = { value = true, bluff = true, draw = true, pot_odds = true, fold_weak = true, trap = true }
local SEEDS = 30
local STACK = 1000
local HEAT_STEPS, MIN_PER_PROFILE = 3, 150

local function roster_of(st, list)
    local roster = {}
    for seat in ipairs(st.players) do
        roster[seat] = { seat = seat, profile_id = list[seat % #list + 1].id }
    end
    return roster
end

local function decision_for(st, roster, profile, level, seed)
    local seat_view = view.for_seat(st, st.to_act, roster)
    return decide.decide(seat_view, profile, level, rng.new(seed), clock.stepping(), DEADLINE_MS)
end

local function with_reason(decision)
    local action = decision.action
    return { type = action.type, amount = action.amount, reason = decision.reason }
end

describe("decide on random engine states", function()
    local es, en = i18n.new("es"), i18n.new("en")

    local function assert_sound(st, decision)
        local action = with_reason(decision)
        assert.is_truthy(reducer.apply(st, st.to_act, action), "illegal " .. tostring(action.type))
        if actions.legal(st).check then
            assert.are_not.equal("fold", action.type)
        end
        local reason = decision.reason
        assert.is_true(LINES[reason.line], tostring(reason.line))
        assert.is_true(reason.equity >= 0 and reason.equity <= 1, "equity " .. reason.equity)
        assert.is_true(reason.pot_odds >= 0 and reason.pot_odds <= 1, "pot odds " .. reason.pot_odds)
        assert.are_not.equal(reason.note_key, es(reason.note_key))
        assert.are_not.equal(reason.note_key, en(reason.note_key))
    end

    it("always picks a legal action, never folds a free check and explains itself in both languages", function()
        local generator, list, decisions, per_profile = rng.new(20261209), profiles.list(), 0, {}
        for hand = 1, RANDOM_HANDS do
            local scenario = random_play.scenario(generator)
            local st = state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, hand)
            random_play.play_hand(st, generator, function(current)
                local base = list[(hand + current.to_act) % #list + 1]
                local profile = profiles.tilted(base, (hand % HEAT_STEPS) / (HEAT_STEPS - 1))
                local level = LEVELS[(hand + decisions) % #LEVELS + 1]
                assert_sound(current, decision_for(current, roster_of(current, list), profile, level, decisions))
                per_profile[base.id] = (per_profile[base.id] or 0) + 1
                decisions = decisions + 1
            end)
        end
        assert.is_true(decisions > 3000)
        for _, id in ipairs(profiles.ids()) do
            assert.is_true((per_profile[id] or 0) >= MIN_PER_PROFILE, id .. " was barely exercised")
        end
    end)

    it("is a pure function of the view, the seed and the difficulty", function()
        local scenario = random_play.scenario(rng.new(5))
        local st = state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, 1)
        local roster = roster_of(st, profiles.list())
        for _, level in ipairs(LEVELS) do
            local first = decision_for(st, roster, profiles.get("lag"), level, 77)
            local again = freeze.assert_unchanged(st, function()
                return decision_for(st, roster, profiles.get("lag"), level, 77)
            end)
            assert.is_true(freeze.deep_equal(first, again), level)
        end
    end)

    it("takes the same single draw from the bots stream whatever it decides", function()
        local st = state.new_hand(harness.config(), { { seat = 1, stack = STACK }, { seat = 2, stack = STACK } }, 1,
            harness.deck({ [1] = "As Ad", [2] = "7c 2d" }), 1)
        local roster = roster_of(st, profiles.list())
        local stream = rng.new(9)
        decide.decide(view.for_seat(st, st.to_act, roster), profiles.get("tag"), "hard", stream, clock.stepping())
        local expected = rng.new(9)
        rng.next_int(expected, 2147483647)
        assert.are.same(rng.snapshot(expected), rng.snapshot(stream))
    end)
end)

local function table_of(holes, button, stacks)
    return (harness.hand({
        stacks = stacks or { [1] = STACK, [2] = STACK, [3] = STACK },
        holes = holes,
        board = "9c 5d 2s Kh 3c",
        button = button,
    }))
end

local function roster_for(profile_id)
    local roster = {}
    for seat = 1, 3 do
        roster[seat] = { seat = seat, profile_id = profile_id }
    end
    return roster
end

local function kinds(st, profile, level)
    local seen = {}
    for seed = 1, SEEDS do
        local seat = st.to_act
        local decision = decision_for(st, roster_for(profile.id), profile, level, seed)
        assert.is_truthy(reducer.apply(st, seat, with_reason(decision)))
        seen[decision.action.type] = (seen[decision.action.type] or 0) + 1
    end
    return seen
end

describe("decide sanity", function()
    it("never throws away a premium pair before the flop", function()
        local st = table_of({ [1] = "As Ad", [2] = "7c 2d", [3] = "Qh Jd" }, 1)
        for _, profile in ipairs(profiles.list()) do
            assert.is_nil(kinds(st, profile, "hard").fold, profile.id)
        end
    end)

    it("folds trash from early position for the tightest profile", function()
        local st = table_of({ [1] = "7c 2d", [2] = "As Ad", [3] = "Qh Jd" }, 1)
        assert.are.same({ fold = SEEDS }, kinds(st, profiles.get("rock"), "hard"))
    end)

    it("keeps a set against a bet instead of folding it", function()
        local st = table_of({ [1] = "Ac Kd", [2] = "7c 8c", [3] = "9h 9d" }, 1)
        st = harness.play(st, { "1 call", "2 call", "3 check", "2 bet 40" })
        assert.are.equal(3, st.to_act)
        assert.is_nil(kinds(st, profiles.get("tag"), "normal").fold)
    end)

    it("pays a nearly free price to see a flop even with trash", function()
        local short = { [1] = 12, [2] = STACK, [3] = STACK }
        local st = table_of({ [1] = "As Ad", [2] = "Qh Jd", [3] = "7c 2d" }, 1, short)
        st = harness.play(st, { "1 all_in", "2 fold" })
        assert.are.equal(3, st.to_act)
        for _, level in ipairs(LEVELS) do
            assert.are.same({ call = SEEDS }, kinds(st, profiles.get("rock"), level))
        end
    end)
end)
