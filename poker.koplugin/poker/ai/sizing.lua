local dice = require("poker/ai/dice")
local intent = require("poker/ai/intent")

local sizing = {}

local FLAT_FRACTIONS = { 1 / 3, 1 / 2, 2 / 3 }
local STRENGTH_STEPS = { { 0.8, 1 }, { 0.6, 2 / 3 }, { 0.4, 1 / 2 } }
local THIN_FRACTION = 1 / 3
local BLUFF_FRACTION = 1 / 2
local SHOVE_POT_FRACTION = 0.6

function sizing.value_fraction(ctx, edge)
    if ctx.setting.sizing == "flat" then
        return dice.pick(ctx.roll, FLAT_FRACTIONS)
    end
    for _, step in ipairs(STRENGTH_STEPS) do
        if edge >= step[1] then
            return step[2]
        end
    end
    return THIN_FRACTION
end

function sizing.bluff_fraction(ctx)
    if ctx.setting.sizing == "flat" then
        return dice.pick(ctx.roll, FLAT_FRACTIONS)
    end
    return BLUFF_FRACTION
end

-- Street total for a bet or raise of `fraction` of the pot once the call is counted.
function sizing.total(ctx, fraction)
    local owed = ctx.to_call
    return ctx.committed + owed + math.floor(fraction * (ctx.pot + owed) + 0.5)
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
