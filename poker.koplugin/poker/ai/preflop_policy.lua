local action_kinds = require("poker/core/engine/action_kinds")
local context = require("poker/ai/context")
local dice = require("poker/ai/dice")
local intent = require("poker/ai/intent")
local preflop = require("poker/ai/preflop")
local sizing = require("poker/ai/sizing")

local FOLD, CHECK, CALL, RAISE = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL, action_kinds.RAISE

local preflop_policy = {}

local OPEN_BASE_BB, OPEN_AGGRESSION_BB = 2.5, 1.0
local THREE_BET_MULT, FOUR_BET_MULT = 3.0, 2.3
local OUT_OF_POSITION_BONUS = 0.5
local SHORT_STACK_BB = 10
local CHEAP_CALL_ODDS = 0.15
local RAISED_EQUITY_SHARE = 0.8
local BLIND_POSITIONS = { sb = true, bb = true }
local RAISE_NOTES = { [0] = "open_raise", [1] = "three_bet" }

local function raise_target(ctx, raises)
    if raises == 0 then
        local open_bb = OPEN_BASE_BB + OPEN_AGGRESSION_BB * ctx.profile.aggression + ctx.scan.limpers
        return ctx.bb * open_bb
    end
    local mult = raises == 1 and THREE_BET_MULT or FOUR_BET_MULT
    mult = mult + (BLIND_POSITIONS[ctx.position] and OUT_OF_POSITION_BONUS or 0)
    return (ctx.committed + ctx.to_call) * mult
end

local function call_choice(ctx, raises, equity)
    local note = raises == 0 and "limp" or "call_raise"
    return context.verdict(ctx, intent.call(ctx.legal), "pot_odds", equity, note)
end

local function raise_choice(ctx, raises, equity)
    local short = ctx.stack <= SHORT_STACK_BB * ctx.bb
    local total = short and ctx.top or sizing.commit(ctx, raise_target(ctx, raises))
    local action = intent.aggress(ctx.legal, total)
    if not action then
        return call_choice(ctx, raises, equity)
    end
    local note = short and "shove_short" or RAISE_NOTES[raises] or "four_bet"
    return context.verdict(ctx, action, "value", equity, note)
end

local function pass_choice(ctx, raises, equity)
    if ctx.legal[CHECK] then
        return context.verdict(ctx, intent.safe(ctx.legal), "pot_odds", equity, "check_option")
    end
    local note = raises == 0 and "fold_preflop" or "fold_to_raise"
    return context.verdict(ctx, intent.safe(ctx.legal), "fold_weak", equity, note)
end

local CHOICES = { [RAISE] = raise_choice, [CALL] = call_choice, [CHECK] = pass_choice, [FOLD] = pass_choice }

-- A limper flat-calls or checks instead of raising, but a short stack still shoves.
local function limp_instead(ctx, choice, raises)
    if choice ~= RAISE or raises > 0 or ctx.stack <= SHORT_STACK_BB * ctx.bb then
        return choice
    end
    if ctx.profile.limp <= 0 or not dice.chance(ctx.roll, ctx.profile.limp) then
        return choice
    end
    return ctx.legal[CALL] and CALL or CHECK
end

local function choose(ctx, class, raises)
    local noise = dice.gauss(ctx.roll, ctx.setting.preflop_noise)
    local choice = preflop.choose(ctx.profile, ctx.position, ctx.players, raises, ctx.to_call / ctx.bb,
        preflop.percentile(class) + noise, ctx.legal[CHECK])
    if choice == FOLD and ctx.to_call > 0 and ctx.pot_odds < CHEAP_CALL_ODDS then
        return CALL
    end
    return limp_instead(ctx, choice, raises)
end

-- Equity against random hands overstates a hand that faces a raise, so each raise takes a share off it.
function preflop_policy.decide(ctx)
    local class = preflop.class_of(ctx.view.hole)
    local raises = ctx.scan.preflop_raises
    local equity = preflop.equity(class, ctx.opponents) * RAISED_EQUITY_SHARE ^ raises
    return CHOICES[choose(ctx, class, raises)](ctx, raises, equity)
end

return preflop_policy
