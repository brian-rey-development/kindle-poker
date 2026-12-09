local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")
local preflop = require("poker/ai/data/preflop_equity")

local pressure = {}

local MAX_FOLD = 0.9
local REFERENCE_REQUIRED_EQUITY = 0.28
local NEUTRAL_STRENGTH = 0.5
local HEADS_UP = 1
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
            return preflop[combos.class_of(c1, c2)][HEADS_UP]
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

local function weaker_first(a, b)
    if a.score ~= b.score then
        return a.score < b.score
    end
    return a.index < b.index
end

-- Mid-rank percentile of each combo among all combos still possible, so equal hands share one value.
local function percentiles(entries)
    local out, count, first = {}, #entries, 1
    while first <= count do
        local last = first
        while last < count and entries[last + 1].score == entries[first].score do
            last = last + 1
        end
        local percentile = ((first - 1) + (last - first + 1) / 2) / count
        for i = first, last do
            out[entries[i].index] = percentile
        end
        first = last + 1
    end
    return out
end

-- Ranks every combo that the hero's cards and the board leave possible, weakest first. It costs one
-- evaluation per combo, so build it once for a spot and share it between opponents.
function pressure.model(blocked, board)
    local score, entries = scorer(board), {}
    for index = 1, combos.COUNT do
        local c1, c2 = combos.cards(index)
        if not blocked[c1] and not blocked[c2] then
            entries[#entries + 1] = { index = index, score = score(c1, c2) }
        end
    end
    table.sort(entries, weaker_first)
    return { entries = entries, percentile = percentiles(entries) }
end

-- Weighted average percentile of the range, 0 for the worst hands and 1 for the best.
function pressure.range_strength(model, range)
    local total, weighted = 0, 0
    for _, entry in ipairs(model.entries) do
        local weight = range[entry.index]
        if weight and weight > 0 then
            total = total + weight
            weighted = weighted + weight * model.percentile[entry.index]
        end
    end
    return total > 0 and weighted / total or NEUTRAL_STRENGTH
end

local function range_weight(model, range)
    local total = 0
    for _, entry in ipairs(model.entries) do
        total = total + (range[entry.index] or 0)
    end
    return total
end

-- The strongest slice of a range holding `keep` of its weight. The combo that crosses the line
-- enters with a partial weight, so the kept mass is exact.
function pressure.continuing_range(model, range, keep)
    local remaining, slice = keep * range_weight(model, range), {}
    for i = #model.entries, 1, -1 do
        local index = model.entries[i].index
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
