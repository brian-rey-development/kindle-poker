local cards = require("poker/core/cards")
local context = require("poker/ai/context")
local dice = require("poker/ai/dice")
local estimate = require("poker/ai/estimate")
local evaluator = require("poker/core/evaluator")
local intent = require("poker/ai/intent")
local sizing = require("poker/ai/sizing")
local strength = require("poker/ai/strength")

local postflop = {}

local VALUE_EDGE_BASE, VALUE_EDGE_AGGRESSION = 0.55, 0.30
local STRONG_EDGE = 0.65
local RAISE_EDGE_BONUS = 0.15
local TRAP_EDGE, TRAP_SHARE = 0.80, 0.40
local VALUE_FREQ_BASE, VALUE_FREQ_AGGRESSION = 0.35, 0.60
local RAISE_FREQ_BASE, RAISE_FREQ_AGGRESSION = 0.15, 0.70
local MIN_DRAW = 0.15
local SEMI_BLUFF_BASE, SEMI_BLUFF_SHARE = 0.10, 0.60
local SEMI_RAISE_SHARE = 0.50
local AIR_EDGE = 0.10
local BLUFF_SCALE, BLUFF_RAISE_SHARE = 0.50, 0.12
local MAX_CBET_OPPONENTS, MULTIWAY_CBET = 2, 0.6
local BASE_MARGIN, PRESSURE_MARGIN, CALL_DOWN_MARGIN = 0.02, 0.12, 0.08
local MAX_PRESSURE = 1.5
local BEATEN_SHARE = 0.5

local function value_edge(profile)
    return VALUE_EDGE_BASE - VALUE_EDGE_AGGRESSION * profile.aggression
end

local function spot_of(ctx)
    local view = ctx.view
    local value = estimate.equity(ctx)
    local fair = 1 / (ctx.opponents + 1)
    return {
        equity = value,
        edge = (value - fair) / (1 - fair),
        draw = strength.draw_of(view.board, view.hole),
    }
end

local function aggressive(ctx, spot, fraction, line, note)
    local action = sizing.action(ctx, fraction)
    if not action then
        return nil
    end
    return context.verdict(ctx, action, line, spot.equity, note)
end

local function trap_check(ctx, spot)
    local chance = TRAP_SHARE * (1 - ctx.profile.aggression)
    if spot.edge >= TRAP_EDGE and dice.chance(ctx.roll, chance) then
        return context.verdict(ctx, intent.safe(ctx.legal), "trap", spot.equity, "trap")
    end
end

local function value_bet(ctx, spot)
    local threshold = value_edge(ctx.profile)
    if spot.edge < threshold then
        return nil
    end
    local frequency = VALUE_FREQ_BASE + VALUE_FREQ_AGGRESSION * ctx.profile.aggression + spot.edge - threshold
    if not dice.chance(ctx.roll, frequency) then
        return nil
    end
    local note = spot.edge >= STRONG_EDGE and "value_bet" or "thin_value"
    return aggressive(ctx, spot, sizing.value_fraction(ctx, spot.edge), "value", note)
end

local function continuation_bet(ctx, spot)
    local view = ctx.view
    if view.street ~= "flop" or ctx.scan.pf_aggressor ~= view.seat or ctx.opponents > MAX_CBET_OPPONENTS then
        return nil
    end
    local frequency = ctx.profile.cbet * (ctx.opponents == 1 and 1 or MULTIWAY_CBET)
    if not dice.chance(ctx.roll, frequency) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), spot.edge > 0 and "value" or "bluff", "cbet")
end

local function semi_bluff_chance(profile)
    return SEMI_BLUFF_BASE + SEMI_BLUFF_SHARE * (profile.aggression + profile.bluff) / 2
end

local function semi_bluff(ctx, spot)
    if spot.draw < MIN_DRAW or not dice.chance(ctx.roll, semi_bluff_chance(ctx.profile)) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), "draw", "semi_bluff")
end

local function air_bluff(ctx, spot)
    local chance = ctx.profile.bluff * BLUFF_SCALE / ctx.opponents
    if spot.edge >= AIR_EDGE or not dice.chance(ctx.roll, chance) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), "bluff", "bluff")
end

local function check_verdict(ctx, spot)
    if spot.edge < AIR_EDGE then
        return context.verdict(ctx, intent.safe(ctx.legal), "fold_weak", spot.equity, "check_weak")
    end
    return context.verdict(ctx, intent.safe(ctx.legal), "pot_odds", spot.equity, "check_medium")
end

local function open_action(ctx, spot)
    return trap_check(ctx, spot) or value_bet(ctx, spot) or continuation_bet(ctx, spot)
        or semi_bluff(ctx, spot) or air_bluff(ctx, spot) or check_verdict(ctx, spot)
end

local function value_raise(ctx, spot)
    if spot.edge < value_edge(ctx.profile) + RAISE_EDGE_BONUS then
        return nil
    end
    local profile = ctx.profile
    if spot.edge >= TRAP_EDGE and dice.chance(ctx.roll, TRAP_SHARE * (1 - profile.aggression)) then
        return context.verdict(ctx, intent.call(ctx.legal), "trap", spot.equity, "trap_call")
    end
    if not dice.chance(ctx.roll, RAISE_FREQ_BASE + RAISE_FREQ_AGGRESSION * profile.aggression) then
        return nil
    end
    return aggressive(ctx, spot, sizing.value_fraction(ctx, spot.edge), "value", "value_raise")
end

local function semi_bluff_raise(ctx, spot)
    local chance = ctx.profile.bluff * ctx.profile.aggression * SEMI_RAISE_SHARE
    if spot.draw < MIN_DRAW or ctx.view.street == "river" or not dice.chance(ctx.roll, chance) then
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

local function made_pair(view)
    local hand = { unpack(view.board) }
    hand[#hand + 1], hand[#hand + 2] = view.hole[1], view.hole[2]
    return evaluator.category(evaluator.evaluate(hand)) == "pair"
end

local function call_verdict(ctx, spot)
    local line, note = "pot_odds", "call_odds"
    if spot.draw >= MIN_DRAW and spot.edge < value_edge(ctx.profile) then
        line, note = "draw", "call_draw"
    elseif spot.edge >= value_edge(ctx.profile) then
        line, note = "value", "call_value"
    elseif made_pair(ctx.view) then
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

local function facing_bet(ctx, spot)
    return value_raise(ctx, spot) or semi_bluff_raise(ctx, spot) or bluff_raise(ctx, spot)
        or continue_or_fold(ctx, spot)
end

function postflop.decide(ctx)
    local spot = spot_of(ctx)
    if ctx.to_call > 0 then
        return facing_bet(ctx, spot)
    end
    return open_action(ctx, spot)
end

return postflop
