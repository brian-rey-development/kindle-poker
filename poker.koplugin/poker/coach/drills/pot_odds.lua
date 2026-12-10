local cards = require("poker/core/cards")
local numbers = require("poker/coach/numbers")
local util = require("poker/core/util")

local pot_odds = {}

local POTS = { 60, 80, 100, 120, 150, 200, 240, 300, 400, 500, 600, 800, 1000 }
local BET_FRACTIONS = { 1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4, 1 }
local BET_STEP = 10
local MAX_ATTEMPTS = 100
local OPTION_COUNT = 4

local function round_to(value, step)
    return math.max(step, util.round(value / step) * step)
end

local function pick(list, rng)
    return list[rng:next_int(#list)]
end

-- The first value is the right answer, bet / (pot + 2 * bet). The other three are the usual slips,
-- which are measuring the bet against the pot alone, forgetting the caller's own chips and giving
-- the complement.
local function answers(pot, bet)
    return {
        numbers.percent(bet / (pot + 2 * bet)),
        numbers.percent(bet / pot),
        numbers.percent(bet / (pot + bet)),
        numbers.percent(pot / (pot + 2 * bet)),
    }
end

local function all_distinct(values)
    local seen = {}
    for _, value in ipairs(values) do
        if seen[value] then
            return false
        end
        seen[value] = true
    end
    return #values == OPTION_COUNT
end

local function option_of(percent)
    return { id = "p" .. percent, label_key = "coach.drill.option.percent", params = { value = percent } }
end

local function build(pot, bet, rng)
    local options = {}
    for i, value in ipairs(answers(pot, bet)) do
        options[i] = option_of(value)
    end
    return {
        kind = "pot_odds",
        prompt = {
            key = "coach.drill.pot_odds.prompt",
            params = { pot = numbers.chips(pot), bet = numbers.chips(bet) },
        },
        spot = { pot = pot, bet = bet },
        options = cards.shuffle(options, rng),
        answer = options[1].id,
    }
end

function pot_odds.generate(rng)
    for _ = 1, MAX_ATTEMPTS do
        local pot = pick(POTS, rng)
        local bet = round_to(pot * pick(BET_FRACTIONS, rng), BET_STEP)
        if all_distinct(answers(pot, bet)) then
            return build(pot, bet, rng)
        end
    end
    error("pot_odds: no distinct answers found")
end

function pot_odds.explain(drill)
    local pot, bet = drill.spot.pot, drill.spot.bet
    return {
        key = "coach.drill.pot_odds.explain",
        params = {
            pot = numbers.chips(pot),
            bet = numbers.chips(bet),
            total = numbers.chips(pot + 2 * bet),
            need = numbers.pct(bet / (pot + 2 * bet)),
        },
    }
end

return pot_odds
