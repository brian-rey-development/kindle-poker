local context = require("poker/ai/context")
local dice = require("poker/ai/dice")
local equity = require("poker/core/equity")
local ranges = require("poker/ai/ranges")
local rng_module = require("poker/core/rng")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local estimate = {}

local SEED_SPACE = 2147483647
local SAMPLING_LABEL = "equity"
local RANGE_BUDGET_SHARE = 0.5

-- A profile that reads opponents narrows every range with full attention, at any difficulty.
local function reading(ctx)
    local reads = ctx.profile.reads
    if reads > 0 then
        return "all", math.max(ctx.setting.attention, reads)
    end
    return ctx.setting.ranges, ctx.setting.attention
end

local function wants_range(ctx, seat)
    local mode = reading(ctx)
    if mode == "all" then
        return true
    end
    return mode == "aggressors" and ctx.scan.aggressor[ctx.view.street] == seat
end

local function range_limit(ctx)
    return { clock = ctx.clock, deadline_ms = ctx.started_ms + ctx.budget_ms * RANGE_BUDGET_SHARE }
end

local function opponents_of(ctx, use_ranges)
    local view, list, limit = ctx.view, {}, range_limit(ctx)
    for _, entry in ipairs(view.seats) do
        if entry.seat ~= view.seat and state.in_hand(entry) then
            local ranged = use_ranges and wants_range(ctx, entry.seat)
            list[#list + 1] = ranged and ranges.estimate(view, entry.seat, ctx.scan, limit) or "random"
        end
    end
    return list
end

local function run(ctx, sampler, opponents)
    return equity.estimate({
        hero = ctx.view.hole,
        board = ctx.view.board,
        opponents = opponents,
        budget_ms = context.remaining_ms(ctx),
        rng = sampler,
        clock = ctx.clock,
        max_samples = ctx.setting.samples,
    })
end

local function raw_equity(ctx)
    local _, attention = reading(ctx)
    local attentive = dice.chance(ctx.roll, attention)
    local sampler = rng_module.derive(rng_module.next_int(ctx.roll, SEED_SPACE), SAMPLING_LABEL)
    local result = run(ctx, sampler, opponents_of(ctx, attentive)) or run(ctx, sampler, opponents_of(ctx, false))
    return result and result.equity or 1 / (ctx.opponents + 1)
end

-- Equity as this bot reads it, with the error its difficulty allows.
function estimate.equity(ctx)
    local noisy = raw_equity(ctx) + dice.gauss(ctx.roll, ctx.setting.equity_noise)
    return util.clamp(noisy, 0, 1)
end

return estimate
