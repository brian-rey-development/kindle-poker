local action_kinds = require("poker/core/engine/action_kinds")
local engine_view = require("poker/core/engine/view")
local equity = require("poker/core/equity")
local budget = require("poker/ai/budget")
local facts = require("poker/ai/facts")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local ranges = require("poker/ai/ranges")
local pressure = require("poker/coach/pressure")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local FOLD, CALL, BET = action_kinds.FOLD, action_kinds.CALL, action_kinds.BET
local RAISE, ALL_IN = action_kinds.RAISE, action_kinds.ALL_IN

local ev = {}

local STANDARD_RAISE_POT_FRACTION = 2 / 3
local DEFAULT_FOLD_TO_PRESSURE = 0.5
local HALF = 2
-- The advice only has to be right to a point or two, and the Kindle never reaches the engine's default.
local TARGET_STDERR = 0.01
local MIN_SAMPLES = 1024

-- Chips an opponent bet beyond what the hero can match go to a side pot the hero cannot win.
local function matchable_pot(view, opponents)
    local hero_total = view.seats[view.seat].committed + view.to_call
    local pot = view.pot
    for _, opponent in ipairs(opponents) do
        pot = pot - math.max(0, opponent.committed - hero_total)
    end
    return pot
end

local function blocked_cards(view)
    local blocked = {}
    for _, list in ipairs({ view.hole, view.board }) do
        for _, card in ipairs(list) do
            blocked[card] = true
        end
    end
    return blocked
end

local function randoms(count)
    local out = {}
    for i = 1, count do
        out[i] = "random"
    end
    return out
end

local function run_equity(view, opponents, rng, clock, budget_ms)
    local spec = { hero = view.hole, board = view.board, budget_ms = budget_ms, rng = rng, clock = clock,
        target_stderr = TARGET_STDERR, min_samples = MIN_SAMPLES }
    spec.opponents = opponents
    local result = equity.estimate(spec)
    if result then
        return result
    end
    spec.opponents = randoms(#opponents)
    return equity.estimate(spec)
end

local function raise_bounds(view)
    local range = view.legal[RAISE] or view.legal[BET]
    if range then
        return range.min, range.max
    end
    local call_total = view.seats[view.seat].committed + view.to_call
    if view.legal[ALL_IN] and view.legal[ALL_IN] > call_total then
        return view.legal[ALL_IN], view.legal[ALL_IN]
    end
end

local function standard_raise_total(view)
    local low, high = raise_bounds(view)
    if not low then
        return nil
    end
    local call_total = view.seats[view.seat].committed + view.to_call
    local target = call_total + math.ceil(STANDARD_RAISE_POT_FRACTION * (view.pot + view.to_call))
    return util.clamp(target, low, high)
end

local function reach_of(opponents)
    local reach = 0
    for _, opponent in ipairs(opponents) do
        reach = math.max(reach, opponent.committed + opponent.stack)
    end
    return reach
end

local function fold_to_pressure(opponent)
    local profile = opponent.profile_id and profiles.get(opponent.profile_id)
    return profile and profile.fold_to_pressure or DEFAULT_FOLD_TO_PRESSURE
end

local function call_costs(opponents, total)
    local costs, sum = {}, 0
    for i, opponent in ipairs(opponents) do
        costs[i] = math.min(total, opponent.committed + opponent.stack) - opponent.committed
        sum = sum + costs[i]
    end
    return costs, sum
end

local function fold_probabilities(ctx, costs, final_pot)
    local folds = {}
    for i, opponent in ipairs(ctx.opponents) do
        folds[i] = 0
        if opponent.status == statuses.ACTIVE then
            local strength = pressure.range_strength(ctx.model, ctx.ranges[i])
            folds[i] = pressure.fold_probability(fold_to_pressure(opponent), costs[i], final_pot, strength)
        end
    end
    return folds
end

local function continuing_ranges(ctx, folds)
    local out = {}
    for i, range in ipairs(ctx.ranges) do
        out[i] = pressure.continuing_range(ctx.model, range, 1 - folds[i])
    end
    return out
end

local function all_fold_probability(folds)
    local product = 1
    for _, fold in ipairs(folds) do
        product = product * fold
    end
    return product
end

local function sum_of(list)
    local sum = 0
    for _, value in ipairs(list) do
        sum = sum + value
    end
    return sum
end

-- Equity against the part of each range that would stay in, so a raise is not credited with
-- the hands that fold. Without any fold equity the base estimate already answers it.
local function called_equity(ctx, folds)
    if sum_of(folds) == 0 then
        return ctx.base.equity, ctx.base.stderr
    end
    local kept = continuing_ranges(ctx, folds)
    local result = run_equity(ctx.view, kept, ctx.rng, ctx.clock, ctx.second_budget)
    if not result then
        return ctx.base.equity, ctx.base.stderr
    end
    return result.equity, result.stderr
end

-- Chips in the pot when somebody calls, each opponent weighted by the chance that he stays in.
-- The pot is only played when not everybody folds, so the chips already in weigh (1 - all_fold).
local function called_pot_mass(ctx, added, costs, folds, all_fold)
    local mass = (1 - all_fold) * (ctx.view.pot + added)
    for i, cost in ipairs(costs) do
        mass = mass + (1 - folds[i]) * cost
    end
    return mass
end

local function raise_outcome(ctx, total)
    local view = ctx.view
    local effective = math.min(total, reach_of(ctx.opponents))
    local added = effective - view.seats[view.seat].committed
    local costs, matched = call_costs(ctx.opponents, effective)
    local folds = fold_probabilities(ctx, costs, view.pot + added + matched)
    local all_fold = all_fold_probability(folds)
    local called, stderr = called_equity(ctx, folds)
    local mass = called_pot_mass(ctx, added, costs, folds, all_fold)
    return {
        total = total,
        added = added,
        fold_prob = all_fold,
        equity = called,
        value = all_fold * view.pot + called * mass - (1 - all_fold) * added,
        noise = stderr * mass,
    }
end

local function opponent_ranges(view, opponents, scan, limit)
    local out = {}
    for i, opponent in ipairs(opponents) do
        out[i] = ranges.estimate(view, opponent.seat, scan, limit)
    end
    return out
end

local function raise_total_for(view, opponents, chosen_total)
    if chosen_total then
        return chosen_total
    end
    local can_be_called = reach_of(opponents) > view.seats[view.seat].committed + view.to_call
    return can_be_called and standard_raise_total(view) or nil
end

-- Before the flop, a rival who has not acted can hold anything, and that equity is already in a table.
local function all_unread(view, opponents, scan)
    if #view.board > 0 then
        return false
    end
    for _, opponent in ipairs(opponents) do
        if scan.by_seat[opponent.seat] then
            return false
        end
    end
    return true
end

local function base_equity(view, ctx, scan, budget_ms)
    if all_unread(view, ctx.opponents, scan) then
        return { equity = preflop.equity(preflop.class_of(view.hole), #ctx.opponents), stderr = 0 }
    end
    return run_equity(view, ctx.ranges, ctx.rng, ctx.clock, budget_ms)
end

local function context_of(view, rng, clock, budget_ms)
    local opponents = engine_view.opponents(view.seats, view.seat)
    if #opponents == 0 then
        return util.fail("no_opponents")
    end
    local first = math.floor(budget_ms / HALF)
    local ctx = { view = view, opponents = opponents, rng = rng, clock = clock, second_budget = budget_ms - first }
    local limit = { clock = clock, deadline_ms = clock.now_ms() + first * budget.RANGE_SHARE }
    local scan = facts.scan(view)
    ctx.ranges = opponent_ranges(view, opponents, scan, limit)
    ctx.model = pressure.model(blocked_cards(view), view.board)
    local base, err = base_equity(view, ctx, scan, first)
    if not base then
        return nil, err
    end
    ctx.base = base
    return ctx
end

local function base_result(view, ctx)
    local pot = matchable_pot(view, ctx.opponents)
    return {
        equity = ctx.base.equity,
        stderr = ctx.base.stderr,
        pot = pot,
        pot_odds = view.to_call > 0 and view.to_call / (pot + view.to_call) or 0,
        ev = { [FOLD] = 0, [CALL] = ctx.base.equity * (pot + view.to_call) - view.to_call },
        noise = { [FOLD] = 0, [CALL] = ctx.base.stderr * (pot + view.to_call) },
    }
end

-- Values are chips won or lost from now on, so folding is always 0. When the hero already faces a
-- bet the call value is equity * (pot + call) - call. A free check is equity * pot, which treats
-- the rest of the hand as checked down. The raise value mixes the pot won when everybody folds with
-- the called outcome. chosen_total asks for the value of a specific bet or raise size.
function ev.analyze(view, rng, clock, budget_ms, chosen_total)
    if not view.legal[FOLD] then
        return util.fail("not_your_turn")
    end
    local ctx, err = context_of(view, rng, clock, budget_ms)
    if not ctx then
        return nil, err
    end
    local result = base_result(view, ctx)
    local total = raise_total_for(view, ctx.opponents, chosen_total)
    if total then
        result.raise = raise_outcome(ctx, total)
        result.ev[RAISE] = result.raise.value
        result.noise[RAISE] = result.raise.noise
    end
    return result
end

return ev
