local balance = require("poker/ai/balance")
local estimate = require("poker/ai/estimate")
local evaluator = require("poker/core/evaluator")
local context = require("poker/ai/context")
local sizing = require("poker/ai/sizing")
local strength = require("poker/ai/strength")

local postflop_spot = {}

postflop_spot.MIN_DRAW = 0.15

local VALUE_EDGE_BASE, VALUE_EDGE_AGGRESSION = 0.55, 0.30

function postflop_spot.value_edge(ctx)
    return VALUE_EDGE_BASE - VALUE_EDGE_AGGRESSION * ctx.profile.aggression - balance.thin_value(ctx)
end

local function made_category(view)
    local hand = { unpack(view.board) }
    hand[#hand + 1], hand[#hand + 2] = view.hole[1], view.hole[2]
    return evaluator.category(evaluator.evaluate(hand))
end

function postflop_spot.of(ctx)
    local view = ctx.view
    local value = estimate.equity(ctx)
    local fair = 1 / (ctx.opponents + 1)
    return {
        equity = value,
        edge = (value - fair) / (1 - fair),
        draw = strength.draw_of(view.board, view.hole),
        made = made_category(view),
    }
end

function postflop_spot.aggressive(ctx, spot, fraction, line, note)
    local action = sizing.action(ctx, fraction)
    if not action then
        return nil
    end
    return context.verdict(ctx, action, line, spot.equity, note)
end

return postflop_spot
