local action_kinds = require("poker/core/engine/action_kinds")
local numbers = require("poker/coach/numbers")
local verdicts = require("poker/core/verdicts")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local explain = {}

local GOOD, GOOD_FREE = verdicts.GOOD, "good_free"

local ADVICE = {
    [FOLD] = "coach.advise.fold",
    [CALL] = "coach.advise.call",
    [CHECK] = "coach.advise.check",
    [BET] = "coach.advise.bet",
    [RAISE] = "coach.advise.raise",
}

-- Indexed by what the hero did, then by what would have been better, or by GOOD when nothing would.
local REVIEW = {
    [FOLD] = {
        [GOOD] = "coach.review.fold_good",
        [GOOD_FREE] = "coach.review.fold_good_free",
        [CALL] = "coach.review.fold_bad_call",
        [CHECK] = "coach.review.fold_bad_check",
        aggressive = "coach.review.fold_bad_aggressive",
    },
    [CALL] = {
        [GOOD] = "coach.review.call_good",
        [FOLD] = "coach.review.call_bad_fold",
        aggressive = "coach.review.call_bad_aggressive",
    },
    [CHECK] = {
        [GOOD] = "coach.review.check_good",
        aggressive = "coach.review.check_bad_aggressive",
    },
    [BET] = {
        [GOOD] = "coach.review.bet_good",
        [CHECK] = "coach.review.bet_bad_check",
    },
    [RAISE] = {
        [GOOD] = "coach.review.raise_good",
        [FOLD] = "coach.review.raise_bad_fold",
        [CALL] = "coach.review.raise_bad_call",
        [CHECK] = "coach.review.raise_bad_check",
    },
}
local GENERIC_REVIEW = "coach.review.generic"

local function spot_params(view, analysis)
    local raise = analysis.raise
    return {
        equity = numbers.pct(analysis.equity),
        need = numbers.pct(analysis.pot_odds),
        toCall = numbers.chips(view.to_call),
        evCall = numbers.chips(analysis.ev[CALL]),
        evRaise = raise and numbers.chips(raise.value) or nil,
        amount = raise and numbers.chips(raise.total) or nil,
        foldPct = raise and numbers.pct(raise.fold_prob) or nil,
    }
end

-- A raise that costs nothing to call is a bet as far as the text goes, as on the option of the big blind.
function explain.advice(view, analysis, action)
    local kind = action.type
    if kind == ALL_IN or (kind == RAISE and view.to_call == 0) then
        kind = view.to_call == 0 and BET or RAISE
    end
    return { key = ADVICE[kind], params = spot_params(view, analysis) }
end

local function passive_label(view)
    return view.legal[CHECK] and CHECK or CALL
end

local function better_label(view, analysis, detail)
    local beats_folding = detail.kind == FOLD and analysis.ev[CALL] > detail.chosen_ev
    if beats_folding then
        return passive_label(view)
    end
    if detail.best == RAISE then
        return "aggressive"
    end
    return detail.best == CALL and passive_label(view) or detail.best
end

local function good_label(view, detail)
    return detail.kind == FOLD and view.legal[CHECK] and GOOD_FREE or GOOD
end

local function review_params(view, analysis, detail)
    local params = spot_params(view, analysis)
    params.chosenEv = numbers.chips(detail.chosen_ev)
    params.bestEv = numbers.chips(detail.best_ev)
    params.loss = numbers.chips(detail.loss)
    params.lossBb = numbers.big_blinds(detail.loss, view.blinds.big)
    return params
end

-- detail = { kind, best, verdict, chosen_ev, best_ev, loss }. kind is the action the hero took
-- (an action kind) and best is the key of the highest value option.
function explain.review(view, analysis, detail)
    local keys = REVIEW[detail.kind] or {}
    local label = detail.verdict == GOOD and good_label(view, detail) or better_label(view, analysis, detail)
    return {
        key = keys[label] or GENERIC_REVIEW,
        params = review_params(view, analysis, detail),
    }
end

return explain
