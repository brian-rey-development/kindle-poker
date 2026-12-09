local numbers = require("poker/coach/numbers")

local explain = {}

local ADVICE = {
    fold = "coach.advise.fold",
    call = "coach.advise.call",
    check = "coach.advise.check",
    bet = "coach.advise.bet",
    raise = "coach.advise.raise",
}

-- Indexed by what the hero did, then by what would have been better. "good" is the verdict key.
local REVIEW = {
    fold = {
        good = "coach.review.fold_good",
        good_free = "coach.review.fold_good_free",
        call = "coach.review.fold_bad_call",
        check = "coach.review.fold_bad_check",
        aggressive = "coach.review.fold_bad_aggressive",
    },
    call = {
        good = "coach.review.call_good",
        fold = "coach.review.call_bad_fold",
        aggressive = "coach.review.call_bad_aggressive",
    },
    check = {
        good = "coach.review.check_good",
        aggressive = "coach.review.check_bad_aggressive",
    },
    bet = {
        good = "coach.review.bet_good",
        check = "coach.review.bet_bad_check",
    },
    raise = {
        good = "coach.review.raise_good",
        fold = "coach.review.raise_bad_fold",
        call = "coach.review.raise_bad_call",
        check = "coach.review.raise_bad_check",
    },
}
local GENERIC_REVIEW = "coach.review.generic"

local function spot_params(view, analysis)
    local raise = analysis.raise
    return {
        equity = numbers.percent(analysis.equity),
        need = numbers.percent(analysis.pot_odds),
        toCall = numbers.chips(view.to_call),
        evCall = numbers.chips(analysis.ev.call),
        evRaise = raise and numbers.chips(raise.value) or nil,
        amount = raise and numbers.chips(raise.total) or nil,
        foldPct = raise and numbers.percent(raise.fold_prob) or nil,
    }
end

-- A raise that costs nothing to call is a bet as far as the text goes, as on the option of the big blind.
function explain.advice(view, analysis, action)
    local kind = action.type
    if kind == "all_in" or (kind == "raise" and view.to_call == 0) then
        kind = view.to_call == 0 and "bet" or "raise"
    end
    return { key = ADVICE[kind], params = spot_params(view, analysis) }
end

local function passive_label(view)
    return view.legal.check and "check" or "call"
end

local function better_label(view, analysis, detail)
    local beats_folding = detail.kind == "fold" and analysis.ev.call > detail.chosen_ev
    if beats_folding then
        return passive_label(view)
    end
    if detail.best == "raise" then
        return "aggressive"
    end
    return detail.best == "call" and passive_label(view) or detail.best
end

local function good_label(view, detail)
    return detail.kind == "fold" and view.legal.check and "good_free" or "good"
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
-- ("fold", "call", "check", "bet" or "raise") and best is the key of the highest value option.
function explain.review(view, analysis, detail)
    local keys = REVIEW[detail.kind] or {}
    local label = detail.verdict == "good" and good_label(view, detail) or better_label(view, analysis, detail)
    return {
        key = keys[label] or GENERIC_REVIEW,
        params = review_params(view, analysis, detail),
    }
end

return explain
