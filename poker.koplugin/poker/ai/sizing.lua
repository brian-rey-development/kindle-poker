local balance = require("poker/ai/balance")
local dice = require("poker/ai/dice")
local intent = require("poker/ai/intent")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local sizing = {}

local FLAT_FRACTIONS = { 1 / 3, 1 / 2, 2 / 3 }
local STRENGTH_STEPS = { { 0.8, 1 }, { 0.6, 2 / 3 }, { 0.4, 1 / 2 } }
local THIN_FRACTION = 1 / 3
local BLUFF_FRACTION = 1 / 2
local SHOVE_POT_FRACTION = 0.6
local POT_FRACTION = 1
local BIG_RIVER_SLOWPLAY, BIG_RIVER_EDGE = 0.5, 0.6

local function strength_fraction(edge)
    for _, step in ipairs(STRENGTH_STEPS) do
        if edge >= step[1] then
            return step[2]
        end
    end
    return THIN_FRACTION
end

-- A slowplayer that reaches the river with a strong hand bets the pot, since that is where it collects.
local function river_fraction(ctx, edge, fraction)
    local collecting = ctx.view.street == state.RIVER and ctx.profile.slowplay >= BIG_RIVER_SLOWPLAY
    if collecting and edge >= BIG_RIVER_EDGE then
        return math.max(fraction, POT_FRACTION)
    end
    return fraction
end

function sizing.value_fraction(ctx, edge)
    if ctx.setting.sizing == "flat" then
        return dice.pick(ctx.roll, FLAT_FRACTIONS)
    end
    return balance.mix_size(ctx, river_fraction(ctx, edge, strength_fraction(edge)))
end

function sizing.bluff_fraction(ctx)
    if ctx.setting.sizing == "flat" then
        return dice.pick(ctx.roll, FLAT_FRACTIONS)
    end
    return balance.mix_size(ctx, BLUFF_FRACTION)
end

-- Street total for a bet or raise of `fraction` of the pot once the call is counted.
function sizing.total(ctx, fraction)
    local owed = ctx.to_call
    return ctx.committed + owed + util.round(fraction * (ctx.pot + owed))
end

-- A bet that leaves little behind is a shove, since the rest of the stack is committed anyway.
function sizing.commit(ctx, total)
    total = math.min(total, ctx.top)
    local added = total - ctx.committed
    if ctx.top - total <= SHOVE_POT_FRACTION * (ctx.pot + added) then
        return ctx.top
    end
    return total
end

function sizing.action(ctx, fraction)
    return intent.aggress(ctx.legal, sizing.commit(ctx, sizing.total(ctx, fraction)))
end

return sizing
