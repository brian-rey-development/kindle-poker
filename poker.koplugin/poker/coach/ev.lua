local action_kinds = require("poker/core/engine/action_kinds")
local engine_view = require("poker/core/engine/view")
local budget = require("poker/ai/budget")
local ev_equity = require("poker/coach/ev_equity")
local facts = require("poker/ai/facts")
local preflop = require("poker/ai/preflop")
local pressure = require("poker/coach/pressure")
local raise_value = require("poker/coach/raise_value")
local ranges = require("poker/ai/ranges")
local util = require("poker/core/util")

local FOLD, CALL, RAISE = action_kinds.FOLD, action_kinds.CALL, action_kinds.RAISE

local ev = {}

local HALF = 2

-- Chips an opponent bet beyond what the hero can match go to a side pot the hero cannot win.
local function matchable_pot(view, opponents)
    local hero_total = view.seats[view.seat].committed + view.to_call
    local pot = view.pot
    for _, opponent in ipairs(opponents) do
        pot = pot - math.max(0, opponent.committed - hero_total)
    end
    return pot
end

local function blocked_cards(view)
    local blocked = {}
    for _, list in ipairs({ view.hole, view.board }) do
        for _, card in ipairs(list) do
            blocked[card] = true
        end
    end
    return blocked
end

local function opponent_ranges(view, opponents, scan, limit)
    local out = {}
    for i, opponent in ipairs(opponents) do
        out[i] = ranges.estimate(view, opponent.seat, scan, limit)
    end
    return out
end

-- Before the flop, a rival who has not acted can hold anything, and that equity is already in a table.
local function all_unread(view, opponents, scan)
    if #view.board > 0 then
        return false
    end
    for _, opponent in ipairs(opponents) do
        if scan.by_seat[opponent.seat] then
            return false
        end
    end
    return true
end

local function base_equity(view, ctx, scan, budget_ms)
    if all_unread(view, ctx.opponents, scan) then
        return { equity = preflop.equity(preflop.class_of(view.hole), #ctx.opponents), stderr = 0 }
    end
    return ev_equity.run(view, ctx.ranges, ctx.rng, ctx.clock, budget_ms)
end

local function context_of(view, rng, clock, budget_ms)
    local opponents = engine_view.opponents(view.seats, view.seat)
    if #opponents == 0 then
        return util.fail("no_opponents")
    end
    local first = math.floor(budget_ms / HALF)
    local ctx = { view = view, opponents = opponents, rng = rng, clock = clock, second_budget = budget_ms - first }
    local limit = { clock = clock, deadline_ms = clock.now_ms() + first * budget.RANGE_SHARE }
    local scan = facts.scan(view)
    ctx.ranges = opponent_ranges(view, opponents, scan, limit)
    ctx.model = pressure.model(blocked_cards(view), view.board)
    local base, err = base_equity(view, ctx, scan, first)
    if not base then
        return nil, err
    end
    ctx.base = base
    return ctx
end

local function base_result(view, ctx)
    local pot = matchable_pot(view, ctx.opponents)
    return {
        equity = ctx.base.equity,
        stderr = ctx.base.stderr,
        pot = pot,
        pot_odds = view.to_call > 0 and view.to_call / (pot + view.to_call) or 0,
        ev = { [FOLD] = 0, [CALL] = ctx.base.equity * (pot + view.to_call) - view.to_call },
        noise = { [FOLD] = 0, [CALL] = ctx.base.stderr * (pot + view.to_call) },
    }
end

-- Values are chips won or lost from now on, so folding is always 0. When the hero already faces a
-- bet the call value is equity * (pot + call) - call. A free check is equity * pot, which treats
-- the rest of the hand as checked down. The raise value mixes the pot won when everybody folds with
-- the called outcome. chosen_total asks for the value of a specific bet or raise size.
function ev.analyze(view, rng, clock, budget_ms, chosen_total)
    if not view.legal[FOLD] then
        return util.fail("not_your_turn")
    end
    local ctx, err = context_of(view, rng, clock, budget_ms)
    if not ctx then
        return nil, err
    end
    local result = base_result(view, ctx)
    local total = raise_value.total_for(view, ctx.opponents, chosen_total)
    if total then
        result.raise = raise_value.outcome(ctx, total)
        result.ev[RAISE] = result.raise.value
        result.noise[RAISE] = result.raise.noise
    end
    return result
end

return ev
