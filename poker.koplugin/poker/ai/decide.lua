local context = require("poker/ai/context")
local postflop_facing = require("poker/ai/postflop_facing")
local postflop_open = require("poker/ai/postflop_open")
local postflop_spot = require("poker/ai/postflop_spot")
local preflop_policy = require("poker/ai/preflop_policy")
local state = require("poker/core/engine/state")

local decide = {}

local function postflop(ctx)
    local spot = postflop_spot.of(ctx)
    if ctx.to_call > 0 then
        return postflop_facing.decide(ctx, spot)
    end
    return postflop_open.decide(ctx, spot)
end

-- budget_ms is how long the equity estimate may take, budget.THINK_MS when omitted.
function decide.decide(view, profile, difficulty, rng, clock, budget_ms)
    local ctx = context.new(view, profile, difficulty, rng, clock, budget_ms)
    if view.street == state.PREFLOP then
        return preflop_policy.decide(ctx)
    end
    return postflop(ctx)
end

return decide
