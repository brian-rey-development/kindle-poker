local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")
local preflop = require("poker/ai/data/preflop_equity")
local util = require("poker/core/util")

local pressure = {}

local MAX_FOLD = 0.9
local REFERENCE_REQUIRED_EQUITY = 0.28
local NEUTRAL_STRENGTH = 0.5
local ONE_OPPONENT = 1
local ZERO_BASED_RANK = 0.5
local PREFLOP_SCORE_SCALE = 10000
local MIN_POSTFLOP_BOARD = 3

-- Pot odds of 0.28 are what a two thirds pot bet offers the caller, so a profile folds at its own
-- fold_to_pressure rate to that size and proportionally more or less to bigger or smaller bets.
-- The rate is for a range of average strength. A stronger range folds less and a weaker one more,
-- because the hands that fold are the ones at the bottom of the range.
function pressure.fold_probability(fold_to_pressure, call_cost, final_pot, strength)
    local offered = call_cost / final_pot
    local weakness = (1 - (strength or NEUTRAL_STRENGTH)) / NEUTRAL_STRENGTH
    return math.min(MAX_FOLD, fold_to_pressure * offered / REFERENCE_REQUIRED_EQUITY * weakness)
end

local function scorer(board)
    if #board < MIN_POSTFLOP_BOARD then
        return function(c1, c2)
            return util.round(preflop[combos.class_of(c1, c2)][ONE_OPPONENT] * PREFLOP_SCORE_SCALE)
        end
    end
    return function(c1, c2)
        local hand = { c1, c2 }
        for i, card in ipairs(board) do
            hand[i + 2] = card
        end
        return evaluator.evaluate(hand)
    end
end

-- Mid-rank percentile of each combo among all combos still possible, so equal hands share one value.
local function percentiles(mid, total)
    local out = {}
    for index, rank in pairs(mid) do
        out[index] = (rank - ZERO_BASED_RANK) / total
    end
    return out
end

-- Ranks every combo that the hero's cards and the board leave possible, weakest first. It costs one
-- evaluation per combo, so build it once for a spot and share it between opponents.
function pressure.model(blocked, board)
    local score, scores = scorer(board), {}
    for index = 1, combos.COUNT do
        local c1, c2 = combos.cards(index)
        if not blocked[c1] and not blocked[c2] then
            scores[index] = score(c1, c2)
        end
    end
    local order, mid, total = combos.rank(scores)
    return { order = order, percentile = percentiles(mid, total) }
end

-- Weighted average percentile of the range, 0 for the worst hands and 1 for the best.
function pressure.range_strength(model, range)
    local total, weighted = 0, 0
    for _, index in ipairs(model.order) do
        local weight = range[index]
        if weight and weight > 0 then
            total = total + weight
            weighted = weighted + weight * model.percentile[index]
        end
    end
    return total > 0 and weighted / total or NEUTRAL_STRENGTH
end

local function range_weight(model, range)
    local total = 0
    for _, index in ipairs(model.order) do
        total = total + (range[index] or 0)
    end
    return total
end

-- The strongest slice of a range holding `keep` of its weight. The combo that crosses the line
-- enters with a partial weight, so the kept mass is exact.
function pressure.continuing_range(model, range, keep)
    local remaining, slice = keep * range_weight(model, range), {}
    for i = #model.order, 1, -1 do
        local index = model.order[i]
        local weight = range[index]
        if remaining <= 0 then
            break
        end
        if weight and weight > 0 then
            slice[index] = math.min(weight, remaining)
            remaining = remaining - weight
        end
    end
    return slice
end

return pressure
