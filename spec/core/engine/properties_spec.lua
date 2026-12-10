local random_play = require("support/random_play")
local actions = require("poker/core/engine/actions")
local reducer = require("poker/core/engine/reducer")
local state = require("poker/core/engine/state")
local rng = require("poker/core/rng")
local freeze = require("support/freeze")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

random_play.install_evaluator()

local HANDS = 1500
local REPLAYED_HANDS = 150
local MAX_ACTIONS_PER_HAND = 200

local function stacks_of(st)
    local out = {}
    for i, p in ipairs(st.players) do
        out[i] = p.stack
    end
    return out
end

local function new_hand(seed)
    local scenario = random_play.scenario(rng.new(seed))
    local st, events = state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, 1)
    return st, events, scenario
end

local function every_legal_action(legal)
    local list = {}
    for _, kind in ipairs({ FOLD, CHECK, CALL, ALL_IN }) do
        if legal[kind] then
            list[#list + 1] = { type = kind }
        end
    end
    for _, kind in ipairs({ BET, RAISE }) do
        local range = legal[kind]
        if range then
            local middle = math.floor((range.min + range.max) / 2)
            for _, amount in ipairs({ range.min, middle, range.max }) do
                list[#list + 1] = { type = kind, amount = amount }
            end
        end
    end
    return list
end

local function assert_legal_shape(st, legal)
    local p = st.players[st.to_act]
    local top = p.stack + p.committed
    assert.are.equal(legal[CHECK], legal[CALL] == nil)
    assert.is_true(legal[CALL] == nil or (legal[CALL] > p.committed and legal[CALL] <= top))
    assert.is_true(legal[ALL_IN] == nil or legal[ALL_IN] == top)
    for _, kind in ipairs({ BET, RAISE }) do
        local range = legal[kind]
        assert.is_true(range == nil or (range.min > st.current_bet and range.min <= range.max and range.max <= top))
    end
end

local function assert_all_legal_accepted(st, legal)
    freeze.assert_unchanged(st, function()
        for _, action in ipairs(every_legal_action(legal)) do
            local next_state, events = reducer.apply(st, st.to_act, action)
            assert(next_state, "rejected a legal " .. action.type .. " " .. tostring(action.amount))
            assert.is_true(#events >= 1)
        end
    end)
end

local function assert_illegal_rejected(st, legal)
    freeze.assert_unchanged(st, function()
        for _, attempt in ipairs(random_play.illegal_actions(st, legal)) do
            local next_state, err = reducer.apply(st, attempt.seat, attempt.action)
            assert.is_nil(next_state, "accepted an illegal action " .. tostring(attempt.action and attempt.action.type))
            assert.is_string(err.code)
        end
    end)
end

local function check_step(st, legal)
    assert_legal_shape(st, legal)
    assert_all_legal_accepted(st, legal)
    assert_illegal_rejected(st, legal)
end

local function sum_field(events, event_type, field)
    local sum = 0
    for _, event in ipairs(events) do
        if event.type == event_type then
            sum = sum + event[field]
        end
    end
    return sum
end

local function play_checked(seed)
    local st, start_events, scenario = new_hand(seed)
    local initial = 0
    for _, entry in ipairs(scenario.seat_stacks) do
        initial = initial + entry.stack
    end
    local steps = 0
    local function on_step(current, legal)
        steps = steps + 1
        assert.is_true(steps <= MAX_ACTIONS_PER_HAND, "hand did not terminate")
        assert.are.equal(initial, random_play.chips_on_table(current))
        check_step(current, legal)
    end
    local final, played = random_play.play_hand(st, rng.new(seed + 1), on_step)
    local events = { unpack(start_events) }
    for _, event in ipairs(played) do
        events[#events + 1] = event
    end
    return final, events, initial, scenario
end

local results
local function all_results()
    if not results then
        results = {}
        for seed = 1, HANDS do
            local final, events, initial = play_checked(seed)
            results[seed] = { final = final, events = events, initial = initial }
        end
    end
    return results
end

describe("engine properties over random hands", function()
    it("conserves chips, accepts exactly the legal actions and always terminates", function()
        for seed, result in ipairs(all_results()) do
            local rake = sum_field(result.events, "rake_taken", "amount")
            assert.are.equal(result.initial - rake, random_play.sum_stacks(result.final), "seed " .. seed)
            assert.is_true(reducer.is_over(result.final))
        end
    end)

    it("awards exactly what was committed minus what was returned and raked", function()
        for seed, result in ipairs(all_results()) do
            local events = result.events
            local committed = sum_field(events, "blind_posted", "amount") + sum_field(events, "acted", "added")
            local returned = sum_field(events, "uncalled_returned", "amount")
            local rake = sum_field(events, "rake_taken", "amount")
            local awarded = sum_field(events, "pot_awarded", "amount")
            assert.are.equal(committed - returned - rake, awarded, "seed " .. seed)
        end
    end)

    it("splits every pot into shares that add up to its amount and reports the final stacks", function()
        for seed, result in ipairs(all_results()) do
            for _, award in ipairs(result.events) do
                if award.type == "pot_awarded" then
                    local total = 0
                    for _, share in ipairs(award.shares) do
                        total = total + share
                    end
                    assert.are.equal(award.amount, total, "seed " .. seed)
                    assert.are.equal(#award.winners, #award.shares)
                end
            end
            assert.are.same(stacks_of(result.final), result.events[#result.events].stacks)
        end
    end)

    it("replays identically from the same seed", function()
        for seed = 1, REPLAYED_HANDS do
            local second_state, second_events = play_checked(seed)
            assert.are.same(all_results()[seed].events, second_events)
            assert.are.same(all_results()[seed].final, second_state)
        end
    end)

    it("offers no legal action once the hand is over", function()
        assert.are.same({ fold = false, check = false }, actions.legal(all_results()[7].final))
    end)
end)
