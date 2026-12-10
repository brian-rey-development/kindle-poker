local cards = require("poker/core/cards")
local context = require("poker/ai/context")
local dice = require("poker/ai/dice")
local intent = require("poker/ai/intent")
local postflop_spot = require("poker/ai/postflop_spot")
local sizing = require("poker/ai/sizing")
local state = require("poker/core/engine/state")
local trap = require("poker/ai/trap")

local postflop_facing = {}

local aggressive, value_edge, MIN_DRAW = postflop_spot.aggressive, postflop_spot.value_edge, postflop_spot.MIN_DRAW

local RAISE_EDGE_BONUS = 0.15
local RAISE_FREQ_BASE, RAISE_FREQ_AGGRESSION = 0.15, 0.70
local SEMI_RAISE_SHARE = 0.50
local BLUFF_RAISE_SHARE = 0.12
local BASE_MARGIN, PRESSURE_MARGIN, CALL_DOWN_MARGIN = 0.02, 0.12, 0.08
local MAX_PRESSURE = 1.5
local BEATEN_SHARE = 0.5

local function trap_call(ctx, spot)
    local chance = trap.chance(ctx, spot)
    if chance > 0 and dice.chance(ctx.roll, chance) then
        return context.verdict(ctx, intent.call(ctx.legal), "trap", spot.equity, "trap_call")
    end
end

local function value_raise(ctx, spot)
    if spot.edge < value_edge(ctx) + RAISE_EDGE_BONUS then
        return nil
    end
    local trapped = trap_call(ctx, spot)
    if trapped then
        return trapped
    end
    local frequency = RAISE_FREQ_BASE + RAISE_FREQ_AGGRESSION * ctx.profile.aggression + trap.river_punish(ctx)
    if not dice.chance(ctx.roll, frequency) then
        return nil
    end
    return aggressive(ctx, spot, sizing.value_fraction(ctx, spot.edge), "value", "value_raise")
end

local function semi_bluff_raise(ctx, spot)
    local chance = ctx.profile.bluff * ctx.profile.aggression * SEMI_RAISE_SHARE
    if spot.draw < MIN_DRAW or ctx.view.street == state.RIVER or not dice.chance(ctx.roll, chance) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), "draw", "semi_bluff_raise")
end

local function bluff_raise(ctx, spot)
    local chance = ctx.profile.bluff * ctx.profile.aggression * BLUFF_RAISE_SHARE
    if spot.equity >= ctx.pot_odds or not dice.chance(ctx.roll, chance) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), "bluff", "bluff_raise")
end

local function required_equity(ctx)
    local profile = ctx.profile
    local pressure = math.min(MAX_PRESSURE, ctx.to_call / math.max(ctx.pot - ctx.to_call, 1))
    local margin = BASE_MARGIN + PRESSURE_MARGIN * profile.fold_to_pressure * pressure
        - CALL_DOWN_MARGIN * profile.call_down
    return ctx.pot_odds + margin
end

local function call_verdict(ctx, spot)
    local line, note = "pot_odds", "call_odds"
    if spot.draw >= MIN_DRAW and spot.edge < value_edge(ctx) then
        line, note = "draw", "call_draw"
    elseif spot.edge >= value_edge(ctx) then
        line, note = "value", "call_value"
    elseif spot.made == "pair" then
        note = "pair_defends"
    end
    return context.verdict(ctx, intent.call(ctx.legal), line, spot.equity, note)
end

local function top_rank(list)
    local top = -1
    for _, card in ipairs(list) do
        top = math.max(top, cards.rank(card))
    end
    return top
end

local function fold_note(ctx, spot)
    local view = ctx.view
    if spot.equity < required_equity(ctx) * BEATEN_SHARE then
        return "beaten"
    end
    if top_rank(view.board) > top_rank(view.hole) then
        return "overcard_on_board"
    end
    return "fold_price"
end

local function continue_or_fold(ctx, spot)
    if spot.equity >= required_equity(ctx) then
        return call_verdict(ctx, spot)
    end
    return context.verdict(ctx, intent.safe(ctx.legal), "fold_weak", spot.equity, fold_note(ctx, spot))
end

function postflop_facing.decide(ctx, spot)
    return value_raise(ctx, spot) or semi_bluff_raise(ctx, spot) or bluff_raise(ctx, spot)
        or continue_or_fold(ctx, spot)
end


return postflop_facing
