local cards = require("poker/core/cards")
local equity = require("poker/core/equity")
local evaluator = require("poker/core/evaluator")
local numbers = require("poker/coach/numbers")

local equity_guess = {}

local BOARD_SIZES = { 4, 5 }
local HERO_CARDS = 2
-- Upper limit of each bucket, as a share of the pot won. The last bucket has no limit.
local BUCKET_LIMITS = { 0.25, 0.4, 0.55, 0.7 }
local BUCKET_LABELS = {
    "coach.drill.bucket.b1",
    "coach.drill.bucket.b2",
    "coach.drill.bucket.b3",
    "coach.drill.bucket.b4",
    "coach.drill.bucket.b5",
}
local BOUNDARY_MARGIN = 0.015
local MAX_ATTEMPTS = 100
-- A frozen clock and a huge budget keep the estimate from stopping early, so it enumerates
-- every deal and the answer is exact.
local EXACT_BUDGET_MS = 1e9
local FROZEN_CLOCK = { now_ms = function() return 0 end }

local function cards_text(list)
    local parts = {}
    for i, card in ipairs(list) do
        parts[i] = cards.format(card)
    end
    return table.concat(parts, " ")
end

local function exact_equity(hole, board, rng)
    local result = assert(equity.estimate({
        hero = hole, board = board, opponents = { "random" }, budget_ms = EXACT_BUDGET_MS,
        rng = rng, clock = FROZEN_CLOCK,
    }))
    assert(result.exact, "equity_guess needs an exact equity")
    return result.equity
end

local function bucket_of(value)
    for i, limit in ipairs(BUCKET_LIMITS) do
        if value < limit then
            return i
        end
    end
    return #BUCKET_LIMITS + 1
end

local function near_a_limit(value)
    for _, limit in ipairs(BUCKET_LIMITS) do
        if math.abs(value - limit) < BOUNDARY_MARGIN then
            return true
        end
    end
    return false
end

local function bucket_options()
    local options = {}
    for i, label_key in ipairs(BUCKET_LABELS) do
        options[i] = { id = "b" .. i, label_key = label_key }
    end
    return options
end

local function build(hole, board, value)
    return {
        kind = "equity_guess",
        prompt = {
            key = "coach.drill.equity_guess.prompt",
            params = { hand = cards_text(hole), board = cards_text(board) },
        },
        spot = { hole = hole, board = board, equity = value },
        options = bucket_options(),
        answer = "b" .. bucket_of(value),
    }
end

function equity_guess.generate(rng)
    for _ = 1, MAX_ATTEMPTS do
        local deck = cards.shuffle(cards.deck(), rng)
        local board_size = BOARD_SIZES[rng:next_int(#BOARD_SIZES)]
        local hole = { deck[1], deck[2] }
        local board = { unpack(deck, HERO_CARDS + 1, HERO_CARDS + board_size) }
        local value = exact_equity(hole, board, rng)
        if not near_a_limit(value) then
            return build(hole, board, value)
        end
    end
    error("equity_guess: no clear spot found")
end

function equity_guess.explain(drill, translate)
    local spot = drill.spot
    local hand = { spot.hole[1], spot.hole[2], unpack(spot.board) }
    return {
        key = "coach.drill.equity_guess.explain",
        params = {
            hand = evaluator.render(evaluator.describe(hand), translate),
            equity = numbers.percent(spot.equity),
        },
    }
end

return equity_guess
