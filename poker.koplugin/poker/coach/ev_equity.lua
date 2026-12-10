local equity = require("poker/core/equity")

local ev_equity = {}

-- The advice only has to be right to a point or two, and the Kindle never reaches the engine's default.
local TARGET_STDERR = 0.01
local MIN_SAMPLES = 1024

local function randoms(count)
    local out = {}
    for i = 1, count do
        out[i] = "random"
    end
    return out
end

function ev_equity.run(view, opponents, rng, clock, budget_ms)
    local spec = { hero = view.hole, board = view.board, budget_ms = budget_ms, rng = rng, clock = clock,
        target_stderr = TARGET_STDERR, min_samples = MIN_SAMPLES }
    spec.opponents = opponents
    local result = equity.estimate(spec)
    if result then
        return result
    end
    spec.opponents = randoms(#opponents)
    return equity.estimate(spec)
end

return ev_equity
