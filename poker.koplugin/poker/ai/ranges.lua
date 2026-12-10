local action_kinds = require("poker/core/engine/action_kinds")
local combos = require("poker/core/combos")
local facts = require("poker/ai/facts")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local state = require("poker/core/engine/state")
local strength = require("poker/ai/strength")
local util = require("poker/core/util")

local ranges = {}

local BET, RAISE, CALL, CHECK = action_kinds.BET, action_kinds.RAISE, action_kinds.CALL, action_kinds.CHECK
local BOARD_SIZE = { [state.FLOP] = 3, [state.TURN] = 4, [state.RIVER] = 5 }
local PREFLOP_KIND = { [BET] = RAISE, [RAISE] = RAISE, [CALL] = CALL, [CHECK] = CHECK }

local WEIGHT_FLOOR = 0.03
local BET_LOW, BET_SIZE_SHIFT, BET_RAISE_SHIFT, BET_SPAN = 0.42, 0.10, 0.06, 0.25
local MAX_FRACTION_SHIFT = 1.5
local CALL_LOW, CALL_SIZE_SHIFT, CALL_DOWN_SHIFT, CALL_SPAN = 0.30, 0.12, 0.15, 0.25
local MONSTER_START, MONSTER_RAISE_SHARE = 0.90, 0.5
local DRAW_SCALE, CALL_DRAW_SHARE, AIR_CALL_SHARE = 3.0, 0.9, 0.15
local BLUFF_SHARE, CBET_BLUFF_SHARE, SPLASH_SHARE = 0.6, 0.5, 1.0
local TRAP_START, TRAP_END, TRAP_SHARE = 0.70, 0.95, 0.6
local MEMO_ACTION_SLOTS, MEMO_BOARD_SLOTS = 256, 8
local UNKNOWN_PROFILE = "unknown"

local function ramp(x, low, high)
    if x <= low then
        return 0
    end
    return x >= high and 1 or (x - low) / (high - low)
end

local function bet_params(profile, action, spot)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = BET_LOW + BET_SIZE_SHIFT * size + BET_RAISE_SHIFT * action.raises_before
    local air = math.max(profile.bluff * BLUFF_SHARE, profile.splash * SPLASH_SHARE)
    if spot.cbet then
        air = math.max(air, profile.cbet * CBET_BLUFF_SHARE)
    end
    return { low = low, high = low + BET_SPAN, aggression = profile.aggression, air = air }
end

local function bet_weight(params, pct, draw)
    return math.max(ramp(pct, params.low, params.high), params.aggression * math.min(1, draw * DRAW_SCALE),
        params.air)
end

local function call_params(profile, action)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = CALL_LOW + CALL_SIZE_SHIFT * size - CALL_DOWN_SHIFT * profile.call_down
    return {
        low = low,
        high = low + CALL_SPAN,
        air = profile.call_down * AIR_CALL_SHARE,
        raise_share = MONSTER_RAISE_SHARE * profile.aggression,
    }
end

local function call_weight(params, pct, draw)
    local value = ramp(pct, params.low, params.high) * (1 - params.raise_share * ramp(pct, MONSTER_START, 1))
    return math.max(value, math.min(1, draw * DRAW_SCALE) * CALL_DRAW_SHARE, params.air)
end

local function check_params(profile)
    return { trap = TRAP_SHARE * profile.aggression * (1 - profile.slowplay) }
end

local function check_weight(params, pct)
    return 1 - params.trap * ramp(pct, TRAP_START, TRAP_END)
end

local AGGRESSION_MODEL = { params = bet_params, weight = bet_weight }
local MODELS = {
    [BET] = AGGRESSION_MODEL,
    [RAISE] = AGGRESSION_MODEL,
    [CALL] = { params = call_params, weight = call_weight },
    [CHECK] = { params = check_params, weight = check_weight },
}

local function last_preflop_action(actions)
    local last
    for _, action in ipairs(actions or {}) do
        if action.street == state.PREFLOP and PREFLOP_KIND[action.kind] then
            last = action
        end
    end
    return last
end

local function preflop_prior(view, info, profile, scan)
    local last = last_preflop_action(scan.by_seat[info.seat])
    local low, high = 0, 1
    if last then
        local price_bb = last.added / view.blinds.big
        low, high = preflop.band(profile, info.position, facts.seated_count(view), PREFLOP_KIND[last.kind],
            last.raises_before, price_bb)
    end
    return preflop.combo_weights(low, high)
end

local function narrow(weights, model, params, strengths)
    local pct, draw, weight_of = strengths.pct, strengths.draw, model.weight
    local out = {}
    for index = 1, combos.COUNT do
        local weight, percentile = weights[index], pct[index]
        if weight and percentile then
            out[index] = math.max(weight * weight_of(params, percentile, draw[index] or 0), weight * WEIGHT_FLOOR)
        end
    end
    return out
end

local function out_of_time(limit)
    return limit ~= nil and limit.clock.now_ms() >= limit.deadline_ms
end

local function strengths_for(view, size, limit)
    local ready = strength.peek(view.board, size)
    if ready or not out_of_time(limit) then
        return ready or strength.for_board(view.board, size)
    end
    return nil
end

local function is_cbet(scan, seat, action)
    return scan.pf_aggressor == seat and action.street == state.FLOP and action.raises_before == 0
        and action.kind == BET
end

-- Returns the narrowed weights and whether every action was used, since the clock can run out first.
local function narrow_postflop(weights, view, seat, profile, scan, limit)
    local board_size = #view.board
    for _, action in ipairs(scan.by_seat[seat] or {}) do
        local size, model = BOARD_SIZE[action.street], MODELS[action.kind]
        if size and model and board_size >= size then
            local strengths = strengths_for(view, size, limit)
            if not strengths then
                return weights, false
            end
            local params = model.params(profile, action, { cbet = is_cbet(scan, seat, action) })
            weights = narrow(weights, model, params, strengths)
        end
    end
    return weights, true
end

local function dead_cards(view)
    local dead = {}
    for _, card in ipairs(view.hole) do
        dead[card] = true
    end
    for index = 1, #view.board do
        dead[view.board[index]] = true
    end
    return dead
end

local function without_dead(weights, view)
    local dead, out = dead_cards(view), {}
    for index = 1, combos.COUNT do
        local weight = weights[index]
        if weight then
            local c1, c2 = combos.cards(index)
            if not (dead[c1] or dead[c2]) then
                out[index] = weight
            end
        end
    end
    return out
end

local hand_memos = util.memo(nil, true)

-- A hand is told apart by its first logged event, which every seat's view shares.
-- Each profile id has its own memo because the weights depend on who the seat is read as.
local function memo_of(view, seat)
    local token = view.history[1]
    if not token then
        return nil
    end
    local by_profile = hand_memos.fetch(token, util.memo)
    return by_profile.fetch(view.seats[seat].profile_id or UNKNOWN_PROFILE, util.memo)
end

local function memo_key(seat, scan, board_size)
    local acted = scan.by_seat[seat]
    return (seat * MEMO_ACTION_SLOTS + (acted and #acted or 0)) * MEMO_BOARD_SLOTS + board_size
end

local function narrowed(view, seat, scan, limit)
    local info = view.seats[seat]
    local profile = profiles.for_seat(info.profile_id)
    return narrow_postflop(preflop_prior(view, info, profile, scan), view, seat, profile, scan, limit)
end

-- Weights run from 0 to 1 and are not normalised, so a smaller sum means a narrower range. The caller owns the result.
-- `scan` is the result of facts.scan(view) and is only passed to avoid scanning once per opponent.
-- `limit` is `{ clock, deadline_ms }`: once the clock passes it, actions that need a new board analysis are skipped.
function ranges.estimate(view, seat, scan, limit)
    scan = scan or facts.scan(view)
    local memo = memo_of(view, seat)
    local key = memo_key(seat, scan, #view.board)
    local weights = memo and memo.peek(key)
    if not weights then
        local complete
        weights, complete = narrowed(view, seat, scan, limit)
        if memo and complete then
            memo.put(key, weights)
        end
    end
    return without_dead(weights, view)
end

return ranges
