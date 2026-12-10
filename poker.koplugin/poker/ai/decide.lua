local context = require("poker/ai/context")
local postflop_policy = require("poker/ai/postflop_policy")
local preflop_policy = require("poker/ai/preflop_policy")
local state = require("poker/core/engine/state")

local decide = {}

-- budget_ms is how long the equity estimate may take, budget.THINK_MS when omitted.
function decide.decide(view, profile, difficulty, rng, clock, budget_ms)
    local ctx = context.new(view, profile, difficulty, rng, clock, budget_ms)
    if view.street == state.PREFLOP then
        return preflop_policy.decide(ctx)
    end
    return postflop_policy.decide(ctx)
end

return decide
