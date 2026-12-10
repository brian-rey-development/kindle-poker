local cards = require("poker/core/cards")
local numbers = require("poker/coach/numbers")
local search = require("poker/coach/drills/search")
local util = require("poker/core/util")

local pot_odds = {}

local POTS = { 60, 80, 100, 120, 150, 200, 240, 300, 400, 500, 600, 800, 1000 }
local BET_FRACTIONS = { 1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4, 1 }
local BET_STEP = 10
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
        bet / (pot + 2 * bet),
        bet / pot,
        bet / (pot + bet),
        pot / (pot + 2 * bet),
    }
end

local function whole_percent(ratio)
    return util.round(ratio * util.PER_HUNDRED)
end

-- The player sees whole percents, so two ratios that round to the same percent are one option.
local function all_distinct(ratios)
    local seen = {}
    for _, ratio in ipairs(ratios) do
        local percent = whole_percent(ratio)
        if seen[percent] then
            return false
        end
        seen[percent] = true
    end
    return #ratios == OPTION_COUNT
end

local function option_of(ratio)
    return {
        id = "p" .. whole_percent(ratio),
        label_key = "coach.drill.option.percent",
        params = { value = numbers.pct(ratio) },
    }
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
    return search.first("pot_odds", function()
        local pot = pick(POTS, rng)
        local bet = round_to(pot * pick(BET_FRACTIONS, rng), BET_STEP)
        if all_distinct(answers(pot, bet)) then
            return build(pot, bet, rng)
        end
    end)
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
