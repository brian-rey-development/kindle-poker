local action_kinds = require("poker/core/engine/action_kinds")
local combos = require("poker/core/combos")
local facts = require("poker/ai/facts")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local range_models = require("poker/ai/range_models")
local seating = require("poker/core/engine/seats")
local state = require("poker/core/engine/state")
local strength = require("poker/ai/strength")
local util = require("poker/core/util")

local ranges = {}

local BET, RAISE, CALL, CHECK = action_kinds.BET, action_kinds.RAISE, action_kinds.CALL, action_kinds.CHECK
local BOARD_SIZE = { [state.FLOP] = 3, [state.TURN] = 4, [state.RIVER] = 5 }
local PREFLOP_KIND = { [BET] = RAISE, [RAISE] = RAISE, [CALL] = CALL, [CHECK] = CHECK }

local WEIGHT_FLOOR = 0.03
local MEMO_ACTION_SLOTS, MEMO_BOARD_SLOTS = 256, 8
local UNKNOWN_PROFILE = "unknown"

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
        local players = seating.count(view.seats, seating.is_seated)
        low, high = preflop.band(profile, info.position, players, PREFLOP_KIND[last.kind], last.raises_before, price_bb)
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
        local size, model = BOARD_SIZE[action.street], range_models[action.kind]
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

-- The cards no rival can hold, as a set: the viewer's own and the board.
function ranges.dead_cards(view)
    local dead = {}
    for _, list in ipairs({ view.hole, view.board }) do
        for _, card in ipairs(list) do
            dead[card] = true
        end
    end
    return dead
end

local function without_dead(weights, view)
    local dead, out = ranges.dead_cards(view), {}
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
