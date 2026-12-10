local equity_exact = require("poker/core/equity_exact")
local equity_problem = require("poker/core/equity_problem")
local equity_sampling = require("poker/core/equity_sampling")
local equity_tally = require("poker/core/equity_tally")
local util = require("poker/core/util")

local equity = {}

local run_batch = equity_sampling.run_batch

local DEFAULT_MAX_SAMPLES = 400000
local DEFAULT_TARGET_STDERR = 0.005
local MIN_PRECISE_SAMPLES = 4096

-- Deals this small are enumerated without measuring speed, so a river is always exact.
local INSTANT_DEALS = 1000
local CALIBRATION_MS = 2
local CALIBRATION_MAX_SAMPLES = 2048
local FALLBACK_SAMPLES_PER_MS = 50
local EXACT_HEADROOM = 0.7
local MAX_EXACT_DEALS = 2000000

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
    return run.acc.n >= run.min_samples and equity_tally.stderr_of(run.acc) <= run.target_stderr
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
            return equity_tally.finish(run.acc, false)
        end
        if exact_due(run, now - run.started, now) then
            return equity_exact.run(p)
        end
        if precise_enough(run) then
            return equity_tally.finish(run.acc, false)
        end
    end
end

function equity.estimate(opts)
    local p, err = equity_problem.build(opts)
    if not p then
        return nil, err
    end
    local deals = equity_exact.count_deals(p)
    local allow_exact = opts.exact ~= false
    if allow_exact and deals <= INSTANT_DEALS then
        return equity_exact.run(p)
    end
    local started = opts.clock.now_ms()
    return simulate({
        p = p, opts = opts, acc = equity_tally.new(), deals = deals, started = started,
        deadline = started + opts.budget_ms, try_exact = allow_exact,
        max_samples = opts.max_samples or DEFAULT_MAX_SAMPLES,
        target_stderr = opts.target_stderr or DEFAULT_TARGET_STDERR,
        min_samples = opts.min_samples or MIN_PRECISE_SAMPLES,
    })
end

return equity
