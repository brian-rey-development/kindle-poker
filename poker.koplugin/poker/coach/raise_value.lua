local action_kinds = require("poker/core/engine/action_kinds")
local ev_equity = require("poker/coach/ev_equity")
local pressure = require("poker/coach/pressure")
local profiles = require("poker/ai/profiles")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local raise_value = {}

local STANDARD_RAISE_POT_FRACTION = 2 / 3
local DEFAULT_FOLD_TO_PRESSURE = 0.5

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
    local result = ev_equity.run(ctx.view, kept, ctx.rng, ctx.clock, ctx.raise_budget_ms)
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

function raise_value.outcome(ctx, total)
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

function raise_value.total_for(view, opponents, chosen_total)
    if chosen_total then
        return chosen_total
    end
    local can_be_called = reach_of(opponents) > view.seats[view.seat].committed + view.to_call
    return can_be_called and standard_raise_total(view) or nil
end

return raise_value
