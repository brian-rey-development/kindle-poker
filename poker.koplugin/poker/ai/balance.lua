local dice = require("poker/ai/dice")
local profiles = require("poker/ai/profiles")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local balance = {}

local SIZES = { 1 / 3, 1 / 2, 2 / 3, 1 }
local MIX_CHANCE = 0.35
local STEPS = { -1, 1 }
-- Roughly how much of a typical range is value betting and how much can bluff, which turns the bluff to value
-- ratio a bet size asks for into a chance for a single bluffing hand.
local VALUE_HANDS, BLUFF_HANDS = 0.20, 0.60
local FOLD_BASELINE, MIN_LEAN, MAX_LEAN = 0.45, 0.2, 1.8
local STICKY_BASELINE, THIN_SPAN, SIZE_SPAN = 0.45, 0.5, 1.2

-- Who still sits in the hand is on the table, so a reader can tell how foldy and how sticky the field is.
local function read_table(ctx)
    if ctx.table_read then
        return ctx.table_read
    end
    local view, fold, sticky, count = ctx.view, 0, 0, 0
    for _, entry in ipairs(view.seats) do
        if entry.seat ~= view.seat and state.in_hand(entry) then
            local profile = profiles.get(entry.profile_id) or profiles.unknown()
            fold, sticky, count = fold + profile.fold_to_pressure, sticky + profile.call_down, count + 1
        end
    end
    count = math.max(count, 1)
    ctx.table_read = { fold = fold / count, sticky = sticky / count }
    return ctx.table_read
end

-- Against callers a hand is worth betting for value on thinner terms, against folders it needs more.
function balance.thin_value(ctx)
    if ctx.profile.balance <= 0 then
        return 0
    end
    return ctx.profile.balance * THIN_SPAN * (read_table(ctx).sticky - STICKY_BASELINE)
end

local function neighbour_size(ctx, fraction)
    local nearest = 1
    for i, size in ipairs(SIZES) do
        nearest = math.abs(size - fraction) < math.abs(SIZES[nearest] - fraction) and i or nearest
    end
    return SIZES[util.clamp(nearest + dice.pick(ctx.roll, STEPS), 1, #SIZES)]
end

-- Sizes grow against callers, and now and then a pro steps to the size next to the one it would use.
function balance.mix_size(ctx, fraction)
    local profile = ctx.profile
    if profile.balance <= 0 or ctx.setting.sizing == "flat" then
        return fraction
    end
    if dice.chance(ctx.roll, profile.balance * MIX_CHANCE) then
        return neighbour_size(ctx, fraction)
    end
    return fraction * (1 + profile.balance * SIZE_SPAN * (read_table(ctx).sticky - STICKY_BASELINE))
end

local function fold_lean(ctx)
    return util.clamp(read_table(ctx).fold / FOLD_BASELINE, MIN_LEAN, MAX_LEAN)
end

-- Continuation bets without a hand only pay against a field that folds, so a pro scales them to it.
function balance.cbet_lean(ctx)
    if ctx.profile.balance <= 0 then
        return 1
    end
    return 1 + ctx.profile.balance * (fold_lean(ctx) - 1)
end

-- A bet of f times the pot is balanced when bluffs are f / (1 + 2f) of the betting range, which makes the
-- odds of bluffing with one air hand f / (1 + f) of the odds of value betting. The odds then lean toward the
-- bluffing that the field's tendency to fold can pay for.
function balance.bluff_chance(ctx, fraction, legacy)
    if ctx.profile.balance <= 0 then
        return legacy
    end
    local balanced = fraction / (1 + fraction) * VALUE_HANDS / BLUFF_HANDS / ctx.opponents * fold_lean(ctx)
    return legacy + ctx.profile.balance * (balanced - legacy)
end

return balance
