package.path = "poker.koplugin/?.lua;" .. package.path

local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local equity = require("poker/core/equity")
local evaluator = require("poker/core/evaluator")
local rng = require("poker/core/rng")

local SEED = 20261209
local HAND_POOL = 4096
local CARDS_PER_HAND = 7
local EVAL_ITERATIONS = 3000000
local RUNS = 3
local EQUITY_BUDGET_MS = 150
local MS_PER_SECOND = 1000

local clock = { now_ms = function() return os.clock() * MS_PER_SECOND end }

local function deal_pool(generator)
    local pool = {}
    for i = 0, HAND_POOL - 1 do
        local deck = cards.shuffle(cards.deck(), generator)
        for k = 1, CARDS_PER_HAND do
            pool[i * CARDS_PER_HAND + k] = deck[k]
        end
    end
    return pool
end

local function time_evaluations(pool)
    local evaluate7, checksum = evaluator.evaluate7, 0
    local started = os.clock()
    for i = 0, EVAL_ITERATIONS - 1 do
        local o = (i % HAND_POOL) * CARDS_PER_HAND
        checksum = checksum + evaluate7(pool[o + 1], pool[o + 2], pool[o + 3], pool[o + 4],
            pool[o + 5], pool[o + 6], pool[o + 7])
    end
    return os.clock() - started, checksum
end

local function bench_evaluator()
    local pool, best = deal_pool(rng.new(SEED)), math.huge
    for _ = 1, RUNS do
        best = math.min(best, (time_evaluations(pool)))
    end
    print(string.format("evaluate7   %12.0f evals/s", EVAL_ITERATIONS / best))
end

local function bench_equity(label, board, opponents)
    local result = equity.estimate({
        hero = cards.parse_list("As Ks"), board = cards.parse_list(board), opponents = opponents,
        budget_ms = EQUITY_BUDGET_MS, rng = rng.new(SEED), clock = clock, exact = false,
        max_samples = math.huge,
    })
    print(string.format("equity %-28s %8d samples in %d ms (stderr %.4f)",
        label, result.samples, EQUITY_BUDGET_MS, result.stderr))
end

local function random_opponents(count)
    local out = {}
    for i = 1, count do
        out[i] = "random"
    end
    return out
end

bench_evaluator()
bench_equity("preflop vs 1 random", "", random_opponents(1))
bench_equity("preflop vs 5 random", "", random_opponents(5))
bench_equity("flop vs 1 random", "2c 7d 9h", random_opponents(1))
bench_equity("flop vs top-10% range", "2c 7d 9h", { combos.range({ "AA", "KK", "QQ", "JJ", "AKs", "AKo" }) })
