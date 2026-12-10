local balance = require("poker/ai/balance")
local context = require("poker/ai/context")
local dice = require("poker/ai/dice")
local intent = require("poker/ai/intent")
local postflop_spot = require("poker/ai/postflop_spot")
local sizing = require("poker/ai/sizing")
local state = require("poker/core/engine/state")
local trap = require("poker/ai/trap")

local postflop_open = {}

local aggressive, value_edge, MIN_DRAW = postflop_spot.aggressive, postflop_spot.value_edge, postflop_spot.MIN_DRAW

local STRONG_EDGE = 0.65
local VALUE_FREQ_BASE, VALUE_FREQ_AGGRESSION = 0.35, 0.60
local SEMI_BLUFF_BASE, SEMI_BLUFF_SHARE = 0.10, 0.60
local AIR_EDGE = 0.10
local SPLASH_EDGE, SPLASH_FRACTIONS = 0.30, { 1, 3 / 2 }
local BLUFF_SCALE = 0.50
local MAX_CBET_OPPONENTS, MULTIWAY_CBET = 2, 0.6
local AVERAGED_STATS = 2

local function trap_check(ctx, spot)
    local chance = trap.chance(ctx, spot)
    if chance > 0 and dice.chance(ctx.roll, chance) then
        return context.verdict(ctx, intent.safe(ctx.legal), "trap", spot.equity, "trap")
    end
end

local function value_bet(ctx, spot)
    local threshold = value_edge(ctx)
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
    if view.street ~= state.FLOP or ctx.scan.pf_aggressor ~= view.seat or ctx.opponents > MAX_CBET_OPPONENTS then
        return nil
    end
    local frequency = ctx.profile.cbet * (ctx.opponents == 1 and 1 or MULTIWAY_CBET) * balance.cbet_lean(ctx)
    if not dice.chance(ctx.roll, frequency) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), spot.edge > 0 and "value" or "bluff", "cbet")
end

local function semi_bluff_chance(profile)
    return SEMI_BLUFF_BASE + SEMI_BLUFF_SHARE * (profile.aggression + profile.bluff) / AVERAGED_STATS
end

local function semi_bluff(ctx, spot)
    if spot.draw < MIN_DRAW or not dice.chance(ctx.roll, semi_bluff_chance(ctx.profile)) then
        return nil
    end
    return aggressive(ctx, spot, sizing.bluff_fraction(ctx), "draw", "semi_bluff")
end

local function air_bluff(ctx, spot)
    if spot.edge >= AIR_EDGE then
        return nil
    end
    local fraction = sizing.bluff_fraction(ctx)
    local chance = balance.bluff_chance(ctx, fraction, ctx.profile.bluff * BLUFF_SCALE / ctx.opponents)
    if not dice.chance(ctx.roll, chance) then
        return nil
    end
    return aggressive(ctx, spot, fraction, "bluff", "bluff")
end

local function splash_bet(ctx, spot)
    local chance = ctx.profile.splash
    if spot.edge >= SPLASH_EDGE or chance <= 0 or not dice.chance(ctx.roll, chance) then
        return nil
    end
    return aggressive(ctx, spot, dice.pick(ctx.roll, SPLASH_FRACTIONS), "bluff", "splash")
end

local function check_verdict(ctx, spot)
    if spot.edge < AIR_EDGE then
        return context.verdict(ctx, intent.safe(ctx.legal), "fold_weak", spot.equity, "check_weak")
    end
    return context.verdict(ctx, intent.safe(ctx.legal), "pot_odds", spot.equity, "check_medium")
end

function postflop_open.decide(ctx, spot)
    return trap_check(ctx, spot) or value_bet(ctx, spot) or continuation_bet(ctx, spot)
        or semi_bluff(ctx, spot) or air_bluff(ctx, spot) or splash_bet(ctx, spot) or check_verdict(ctx, spot)
end


return postflop_open
