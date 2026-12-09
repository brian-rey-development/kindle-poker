local difficulty = require("poker/ai/difficulty")
local facts = require("poker/ai/facts")
local rng_module = require("poker/core/rng")

local context = {}

local SEED_SPACE = 2147483647
local DEFAULT_BUDGET_MS = 25
local MIN_EQUITY_MS = 2

local function seat_numbers(view)
    local me = view.seats[view.seat]
    local owed = view.to_call
    return {
        legal = view.legal,
        pot = view.pot,
        to_call = owed,
        pot_odds = owed > 0 and owed / (view.pot + owed) or 0,
        bb = view.blinds.big,
        stack = me.stack,
        committed = me.committed,
        top = me.stack + me.committed,
        position = me.position,
        opponents = view.active_opponents,
        players = facts.seated_count(view),
    }
end

-- Takes a single draw from the caller's generator and works from a private child, so a decision
-- advances the bots stream by the same amount whichever way it goes.
function context.new(view, profile, level, rng, clock, budget_ms)
    local ctx = seat_numbers(view)
    ctx.view, ctx.profile, ctx.setting = view, profile, difficulty.get(level)
    ctx.roll = rng_module.new(rng_module.next_int(rng, SEED_SPACE))
    ctx.clock, ctx.budget_ms = clock, budget_ms or DEFAULT_BUDGET_MS
    ctx.started_ms = clock.now_ms()
    ctx.scan = facts.scan(view)
    return ctx
end

-- What is left of the decision's budget, never less than a short run so the estimate still means something.
function context.remaining_ms(ctx)
    return math.max(MIN_EQUITY_MS, ctx.budget_ms - (ctx.clock.now_ms() - ctx.started_ms))
end

function context.verdict(ctx, action, line, equity, note)
    return {
        action = action,
        reason = { line = line, equity = equity, pot_odds = ctx.pot_odds, note_key = "ai.reason." .. note },
    }
end

return context
