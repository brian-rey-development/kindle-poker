local action_kinds = require("poker/core/engine/action_kinds")
local replay = require("poker/core/engine/replay")
local util = require("poker/core/util")
local verdicts = require("poker/core/verdicts")
local view_of = require("poker/core/engine/view")
local ev = require("poker/coach/ev")
local explain = require("poker/coach/explain")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local analyze = {}

local GOOD_LOSS_BB = 0.5
local MISTAKE_LOSS_BB = 2
local NOISE_SIGMAS = 2
local MIN_RAISE_EDGE_BB = 0.25
local PREFERENCE = { CALL, RAISE, FOLD }
local RAISING_TYPES = util.merge(action_kinds.AGGRESSIVE, { [ALL_IN] = true })
local MIN_FRAME_BUDGET_MS = 10

local function best_key(values, big_blind)
    local best, best_value = nil, -math.huge
    for _, key in ipairs(PREFERENCE) do
        local edge = key == RAISE and MIN_RAISE_EDGE_BB * big_blind or 0
        local value = values[key]
        if value and value > best_value + edge then
            best, best_value = key, value
        end
    end
    return best, best_value
end

local function action_for(view, analysis, key)
    local legal = view.legal
    if key == FOLD then
        return { type = FOLD }
    end
    if key == CALL then
        return { type = legal[CHECK] and CHECK or CALL }
    end
    if legal[BET] then
        return { type = BET, amount = analysis.raise.total }
    end
    return legal[RAISE] and { type = RAISE, amount = analysis.raise.total } or { type = ALL_IN }
end

function analyze.advise(view, rng, clock, budget_ms)
    local analysis, err = ev.analyze(view, rng, clock, budget_ms)
    if not analysis then
        return nil, err
    end
    local key = best_key(analysis.ev, view.blinds.big)
    local action = action_for(view, analysis, key)
    return {
        equity = analysis.equity,
        pot_odds = analysis.pot_odds,
        recommended = action,
        ev = analysis.ev,
        explain = explain.advice(view, analysis, action),
    }
end

local function key_of(action)
    if action.type == FOLD then
        return FOLD
    end
    return RAISING_TYPES[action.type] and RAISE or CALL
end

-- The standard error of an equity estimate moves the value of the option it feeds. A loss within
-- two such errors of the two options compared is not counted against the player.
local function loss_in_blinds(analysis, view, chosen_key, rival_key)
    if not (analysis.ev[chosen_key] and analysis.ev[rival_key]) then
        return 0
    end
    local loss = math.max(0, analysis.ev[rival_key] - analysis.ev[chosen_key])
    local noise = analysis.noise[chosen_key] + analysis.noise[rival_key]
    return math.max(0, loss - NOISE_SIGMAS * noise) / view.blinds.big
end

-- A mistake has to hold against the best of folding and calling, whose values rest on the equity
-- alone. A raise only wins through an estimated fold rate, so losing to one can only be questionable.
local function verdict_for(total_loss_bb, solid_loss_bb)
    if total_loss_bb <= GOOD_LOSS_BB then
        return verdicts.GOOD
    end
    return solid_loss_bb > MISTAKE_LOSS_BB and verdicts.MISTAKE or verdicts.QUESTIONABLE
end

local function judge(view, analysis, action)
    local chosen_key = key_of(action)
    local best, best_value = best_key(analysis.ev, view.blinds.big)
    local solid = analysis.ev[CALL] >= analysis.ev[FOLD] and CALL or FOLD
    local verdict = verdict_for(
        loss_in_blinds(analysis, view, chosen_key, best),
        loss_in_blinds(analysis, view, chosen_key, solid)
    )
    return {
        verdict = verdict, best = best, kind = action.type, best_ev = best_value,
        chosen_ev = analysis.ev[chosen_key], loss = math.max(0, best_value - analysis.ev[chosen_key]),
    }
end

local function review_of(view, analysis, action)
    local detail = judge(view, analysis, action)
    return {
        street = view.street,
        chosen = action,
        verdict = detail.verdict,
        ev = analysis.ev,
        equity = analysis.equity,
        pot_odds = analysis.pot_odds,
        loss = detail.loss,
        best = detail.best,
        explain = explain.review(view, analysis, detail),
    }
end

local function chosen_action(acted)
    local sized = action_kinds.AGGRESSIVE[acted.action]
    return { type = acted.action, amount = sized and acted.to or nil }
end

-- The view carries no roster on purpose: the review judges the hand with what the player could read, never with
-- the hidden profile of a rival.
local function review_frame(frame, seat, rng, clock, budget_ms)
    local view = view_of.for_seat(frame.before, seat)
    local action = chosen_action(frame.acted)
    local analysis, err = ev.analyze(view, rng, clock, budget_ms, action.amount)
    if not analysis then
        return nil, err
    end
    return review_of(view, analysis, action)
end

local function hero_frames(frames, seat)
    local out = {}
    for _, frame in ipairs(frames) do
        if frame.acted and frame.acted.seat == seat then
            out[#out + 1] = frame
        end
    end
    return out
end

-- budget_ms is the total for the whole hand, shared by its decisions, so a long hand cannot take
-- many times the budget. Each decision keeps a minimum so its estimate still means something.
function analyze.review(hand_record, seat, rng, clock, budget_ms)
    local frames, err = replay.frames(hand_record.events)
    if not frames then
        return nil, err
    end
    local mine = hero_frames(frames, seat)
    local frame_budget = math.max(MIN_FRAME_BUDGET_MS, math.floor(budget_ms / math.max(#mine, 1)))
    local reviews = {}
    for _, frame in ipairs(mine) do
        local review, review_err = review_frame(frame, seat, rng, clock, frame_budget)
        if not review then
            return nil, review_err
        end
        reviews[#reviews + 1] = review
    end
    return reviews
end

return analyze
