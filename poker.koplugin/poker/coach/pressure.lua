local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")
local preflop = require("poker/ai/data/preflop_equity")

local pressure = {}

local MAX_FOLD = 0.9
local REFERENCE_REQUIRED_EQUITY = 0.28
local HEADS_UP = 1
local MIN_POSTFLOP_BOARD = 3

-- Pot odds of 0.28 are what a two thirds pot bet offers the caller, so a profile folds at its own
-- fold_to_pressure rate to that size and proportionally more or less to bigger or smaller bets.
function pressure.fold_probability(fold_to_pressure, call_cost, final_pot)
    local offered = call_cost / final_pot
    return math.min(MAX_FOLD, fold_to_pressure * offered / REFERENCE_REQUIRED_EQUITY)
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

local function live_entries(range, blocked, score)
    local entries, total = {}, 0
    for index = 1, combos.COUNT do
        local weight = range[index]
        local c1, c2 = combos.cards(index)
        if weight and weight > 0 and not blocked[c1] and not blocked[c2] then
            entries[#entries + 1] = { index = index, weight = weight, score = score(c1, c2) }
            total = total + weight
        end
    end
    return entries, total
end

local function stronger_first(a, b)
    if a.score ~= b.score then
        return a.score > b.score
    end
    return a.index < b.index
end

-- The strongest slice of a range holding `keep` of its weight. The combo that crosses the line
-- enters with a partial weight, so the kept mass is exact.
function pressure.continuing_range(range, blocked, keep, board)
    local entries, total = live_entries(range, blocked, scorer(board))
    table.sort(entries, stronger_first)
    local remaining, slice = keep * total, {}
    for _, entry in ipairs(entries) do
        if remaining <= 0 then
            break
        end
        slice[entry.index] = math.min(entry.weight, remaining)
        remaining = remaining - entry.weight
    end
    return slice
end

return pressure
