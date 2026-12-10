local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")
local rng_module = require("poker/core/rng")
local util = require("poker/core/util")

local equity = {}

local evaluate7 = evaluator.evaluate7
local draw_below, next_float = rng_module.draw_below, rng_module.next_float

local DECK_SIZE = cards.DECK_SIZE
local BOARD_SIZE, HAND_SIZE = cards.BOARD_SIZE, cards.HAND_SIZE
local CALLER_LEVEL = 3
local VALID_BOARD_SIZES = { [0] = true, [3] = true, [4] = true, [5] = true }

local BATCH_SIZE = 64
local DEFAULT_MAX_SAMPLES = 400000
local DEFAULT_TARGET_STDERR = 0.005
local MIN_PRECISE_SAMPLES = 4096
local MAX_RESTARTS = 1000

-- Deals this small are enumerated without measuring speed, so a river is always exact.
local INSTANT_DEALS = 1000
local CALIBRATION_MS = 2
local CALIBRATION_MAX_SAMPLES = 2048
local FALLBACK_SAMPLES_PER_MS = 50
local EXACT_HEADROOM = 0.7
local MAX_EXACT_DEALS = 2000000

local function choose(n, k)
    local result = 1
    for i = 1, k do
        result = result * (n - k + i) / i
    end
    return result
end

local function mark_known(known, list)
    for _, card in ipairs(list) do
        if known[card] then
            error("equity: repeated card " .. cards.format(card), CALLER_LEVEL)
        end
        known[card] = true
    end
end

local function live_cards(known)
    local live = {}
    for card = 0, DECK_SIZE - 1 do
        if not known[card] then
            live[#live + 1] = card
        end
    end
    return live
end

local function range_source(range, known)
    local source = { c1 = {}, c2 = {}, w = {}, cum = {}, n = 0, total = 0 }
    for index = 1, combos.COUNT do
        local weight = range[index]
        local c1, c2 = combos.cards(index)
        if weight and weight > 0 and not known[c1] and not known[c2] then
            source.n = source.n + 1
            source.total = source.total + weight
            source.c1[source.n], source.c2[source.n] = c1, c2
            source.w[source.n], source.cum[source.n] = weight, source.total
        end
    end
    return source
end

local function build_sources(opponents, known)
    local sources = {}
    for i, opponent in ipairs(opponents) do
        if opponent == "random" then
            sources[i] = { random = true }
        else
            sources[i] = range_source(opponent, known)
            if sources[i].n == 0 then
                return util.fail("empty_range", i)
            end
        end
    end
    return sources
end

local function index_sources(p)
    p.ranged, p.randoms = {}, {}
    for i, source in ipairs(p.sources) do
        local list = source.random and p.randoms or p.ranged
        list[#list + 1] = i
    end
end

local function check_input(opts)
    if #opts.hero ~= HAND_SIZE then
        error("equity: hero needs exactly two cards", CALLER_LEVEL)
    end
    if not VALID_BOARD_SIZES[#opts.board] then
        error("equity: board must have 0, 3, 4 or 5 cards", CALLER_LEVEL)
    end
    if #opts.opponents < 1 then
        error("equity: at least one opponent is required", CALLER_LEVEL)
    end
end

local function new_problem(opts, sources, live)
    local p = { hero1 = opts.hero[1], hero2 = opts.hero[2], live = live, live_size = #live,
        sources = sources, count = #sources, board_fixed = #opts.board, board = {},
        opp1 = {}, opp2 = {}, stamps = {}, stamp = 0 }
    for card = 0, DECK_SIZE - 1 do
        p.stamps[card] = 0
    end
    for i, card in ipairs(opts.board) do
        p.board[i] = card
    end
    index_sources(p)
    return p
end

local function build_problem(opts)
    check_input(opts)
    local known = {}
    mark_known(known, opts.hero)
    mark_known(known, opts.board)
    mark_known(known, opts.dead or {})
    local sources, err = build_sources(opts.opponents, known)
    if not sources then
        return nil, err
    end
    local live = live_cards(known)
    if #live < HAND_SIZE * #sources + BOARD_SIZE - #opts.board then
        error("equity: not enough cards left in the deck", CALLER_LEVEL)
    end
    return new_problem(opts, sources, live)
end

local function pick_hand(source, rng)
    local cum = source.cum
    local target = next_float(rng) * source.total
    local lo, hi = 1, source.n
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if cum[mid] > target then
            hi = mid
        else
            lo = mid + 1
        end
    end
    return source.c1[lo], source.c2[lo]
end

local function draw_live(p, rng)
    local live, stamps, stamp = p.live, p.stamps, p.stamp
    while true do
        local card = live[draw_below(rng, p.live_size)]
        if stamps[card] ~= stamp then
            stamps[card] = stamp
            return card
        end
    end
end

local function deal_ranged(p, rng)
    local stamps, stamp = p.stamps, p.stamp
    for k = 1, #p.ranged do
        local i = p.ranged[k]
        local c1, c2 = pick_hand(p.sources[i], rng)
        if stamps[c1] == stamp or stamps[c2] == stamp then
            return false
        end
        stamps[c1], stamps[c2] = stamp, stamp
        p.opp1[i], p.opp2[i] = c1, c2
    end
    return true
end

local function deal_random(p, rng)
    for k = 1, #p.randoms do
        local i = p.randoms[k]
        p.opp1[i], p.opp2[i] = draw_live(p, rng), draw_live(p, rng)
    end
    for slot = p.board_fixed + 1, BOARD_SIZE do
        p.board[slot] = draw_live(p, rng)
    end
end

local function deal_once(p, rng)
    p.stamp = p.stamp + 1
    if not deal_ranged(p, rng) then
        return false
    end
    deal_random(p, rng)
    return true
end

-- A conflict between two range hands restarts the whole deal, which keeps the joint
-- distribution proportional to the product of the weights.
local function deal_sample(p, rng)
    for _ = 1, MAX_RESTARTS do
        if deal_once(p, rng) then
            return true
        end
    end
    return false
end

local function showdown(p)
    local b = p.board
    local hero = evaluate7(p.hero1, p.hero2, b[1], b[2], b[3], b[4], b[5])
    local ties = 0
    for i = 1, p.count do
        local value = evaluate7(p.opp1[i], p.opp2[i], b[1], b[2], b[3], b[4], b[5])
        if value > hero then
            return 0, false
        end
        if value == hero then
            ties = ties + 1
        end
    end
    if ties == 0 then
        return 1, false
    end
    return 1 / (ties + 1), true
end

local function new_accumulator()
    return { n = 0, weight = 0, sum = 0, sumsq = 0, win = 0, tie = 0 }
end

local function record(acc, weight, share, tied)
    acc.n = acc.n + 1
    acc.weight = acc.weight + weight
    acc.sum = acc.sum + weight * share
    acc.sumsq = acc.sumsq + weight * share * share
    if share == 1 then
        acc.win = acc.win + weight
    elseif tied then
        acc.tie = acc.tie + weight
    end
end

local function stderr_of(acc)
    local mean = acc.sum / acc.weight
    local variance = math.max(0, acc.sumsq / acc.weight - mean * mean)
    return math.sqrt(variance / acc.n)
end

local function finish(acc, exact)
    return {
        equity = acc.sum / acc.weight, win = acc.win / acc.weight, tie = acc.tie / acc.weight,
        samples = acc.n, stderr = not exact and stderr_of(acc) or 0, exact = exact,
    }
end

local function run_batch(p, rng, acc)
    for _ = 1, BATCH_SIZE do
        if not deal_sample(p, rng) then
            return false
        end
        record(acc, 1, showdown(p))
    end
    return true
end

local function walk_board(p, acc, weight, slot, from)
    if slot > BOARD_SIZE then
        return record(acc, weight, showdown(p))
    end
    local live, stamps, stamp = p.live, p.stamps, p.stamp
    for i = from, p.live_size do
        local card = live[i]
        if stamps[card] ~= stamp then
            stamps[card], p.board[slot] = stamp, card
            walk_board(p, acc, weight, slot + 1, i + 1)
            stamps[card] = 0
        end
    end
end

local function materialize_random(p)
    local source = { c1 = {}, c2 = {}, w = {}, n = 0 }
    for i = 1, p.live_size - 1 do
        for j = i + 1, p.live_size do
            source.n = source.n + 1
            source.c1[source.n], source.c2[source.n], source.w[source.n] = p.live[i], p.live[j], 1
        end
    end
    return source
end

local function walk_opponents(p, acc, weight, i)
    if i > p.count then
        return walk_board(p, acc, weight, p.board_fixed + 1, 1)
    end
    local source, stamps, stamp = p.sources[i], p.stamps, p.stamp
    for k = 1, source.n do
        local c1, c2 = source.c1[k], source.c2[k]
        if stamps[c1] ~= stamp and stamps[c2] ~= stamp then
            stamps[c1], stamps[c2] = stamp, stamp
            p.opp1[i], p.opp2[i] = c1, c2
            walk_opponents(p, acc, weight * source.w[k], i + 1)
            stamps[c1], stamps[c2] = 0, 0
        end
    end
end

local function run_exact(p)
    local acc = new_accumulator()
    for i, source in ipairs(p.sources) do
        p.sources[i] = source.random and materialize_random(p) or source
    end
    p.stamp = p.stamp + 1
    walk_opponents(p, acc, 1, 1)
    if acc.n == 0 then
        return util.fail("no_deals")
    end
    return finish(acc, true)
end

local function count_deals(p)
    local deals = choose(p.live_size - HAND_SIZE * p.count, BOARD_SIZE - p.board_fixed)
    for _, source in ipairs(p.sources) do
        deals = deals * (source.random and choose(p.live_size, HAND_SIZE) or source.n)
    end
    return deals
end

local function exact_fits(run, elapsed, now)
    if run.deals > MAX_EXACT_DEALS then
        return false
    end
    local rate = elapsed > 0 and run.acc.n / elapsed or FALLBACK_SAMPLES_PER_MS
    return run.deals / rate <= (run.deadline - now) * EXACT_HEADROOM
end

local function calibrated(run, elapsed)
    return elapsed >= CALIBRATION_MS or run.acc.n >= CALIBRATION_MAX_SAMPLES
end

local function precise_enough(run)
    return run.acc.n >= run.min_samples and stderr_of(run.acc) <= run.target_stderr
end

local function exact_due(run, elapsed, now)
    if not (run.try_exact and calibrated(run, elapsed)) then
        return false
    end
    run.try_exact = false
    return exact_fits(run, elapsed, now)
end

local function simulate(run)
    local p, clock = run.p, run.opts.clock
    while true do
        if not run_batch(p, run.opts.rng, run.acc) then
            return util.fail("unsatisfiable_ranges")
        end
        local now = clock.now_ms()
        if now >= run.deadline or run.acc.n >= run.max_samples then
            return finish(run.acc, false)
        end
        if exact_due(run, now - run.started, now) then
            return run_exact(p)
        end
        if precise_enough(run) then
            return finish(run.acc, false)
        end
    end
end

function equity.estimate(opts)
    local p, err = build_problem(opts)
    if not p then
        return nil, err
    end
    local deals = count_deals(p)
    local allow_exact = opts.exact ~= false
    if allow_exact and deals <= INSTANT_DEALS then
        return run_exact(p)
    end
    local started = opts.clock.now_ms()
    return simulate({
        p = p, opts = opts, acc = new_accumulator(), deals = deals, started = started,
        deadline = started + opts.budget_ms, try_exact = allow_exact,
        max_samples = opts.max_samples or DEFAULT_MAX_SAMPLES,
        target_stderr = opts.target_stderr or DEFAULT_TARGET_STDERR,
        min_samples = opts.min_samples or MIN_PRECISE_SAMPLES,
    })
end

return equity
