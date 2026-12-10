package.path = "poker.koplugin/?.lua;" .. package.path

local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local equity = require("poker/core/equity")
local evaluator = require("poker/core/evaluator")
local rng = require("poker/core/rng")

local SEED = 20261209
local HAND_POOL = 4096
local CARDS_PER_HAND = 7
local HEADS_UP, FULL_RING = 1, 5
local EVAL_ITERATIONS = 3000000
local RUNS = 3
local EQUITY_BUDGET_MS = 150
local MS_PER_SECOND = 1000
local PRESSURE_RUNS = 200
local FULL_BUDGET = 0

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

local function bench_equity(label, board, opponents, target_stderr)
    local started = clock.now_ms()
    local result = equity.estimate({
        hero = cards.parse_list("As Ks"), board = cards.parse_list(board), opponents = opponents,
        budget_ms = EQUITY_BUDGET_MS, rng = rng.new(SEED), clock = clock, exact = false,
        max_samples = math.huge, target_stderr = target_stderr,
    })
    print(string.format("equity %-28s %8d samples in %3.0f ms (stderr %.4f, %s)",
        label, result.samples, clock.now_ms() - started, result.stderr,
        target_stderr == 0 and "full budget" or "early stop"))
end

local function bench_pressure()
    local pressure = require("poker/coach/pressure")
    local board, blocked = cards.parse_list("2c 7d 9h"), {}
    for _, card in ipairs(cards.parse_list("As Ks")) do blocked[card] = true end
    local started = os.clock()
    for _ = 1, PRESSURE_RUNS do
        pressure.model(blocked, board)
    end
    local per_model = (os.clock() - started) * MS_PER_SECOND / PRESSURE_RUNS
    print(string.format("pressure.model flop %12.2f ms per model", per_model))
end

local function random_opponents(count)
    local out = {}
    for i = 1, count do
        out[i] = "random"
    end
    return out
end

local CASES = {
    { label = "preflop vs 1 random", board = "", opponents = random_opponents(HEADS_UP) },
    { label = "preflop vs 5 random", board = "", opponents = random_opponents(FULL_RING) },
    { label = "flop vs 1 random", board = "2c 7d 9h", opponents = random_opponents(HEADS_UP) },
    {
        label = "flop vs top-10% range", board = "2c 7d 9h",
        opponents = { combos.range({ "AA", "KK", "QQ", "JJ", "AKs", "AKo" }) },
    },
}

bench_evaluator()
for _, case in ipairs(CASES) do
    bench_equity(case.label, case.board, case.opponents, FULL_BUDGET)
    bench_equity(case.label, case.board, case.opponents)
end
bench_pressure()
