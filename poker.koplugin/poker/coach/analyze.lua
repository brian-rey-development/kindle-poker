local replay = require("poker/core/engine/replay")
local view_of = require("poker/core/engine/view")
local ev = require("poker/coach/ev")
local explain = require("poker/coach/explain")

local analyze = {}

local GOOD_LOSS_BB = 0.5
local MISTAKE_LOSS_BB = 2
local NOISE_SIGMAS = 2
local MIN_RAISE_EDGE_BB = 0.25
local PREFERENCE = { "call", "raise", "fold" }
local AGGRESSIVE = { bet = true, raise = true, all_in = true }

local function best_key(values, big_blind)
    local best, best_value = nil, -math.huge
    for _, key in ipairs(PREFERENCE) do
        local edge = key == "raise" and MIN_RAISE_EDGE_BB * big_blind or 0
        local value = values[key]
        if value and value > best_value + edge then
            best, best_value = key, value
        end
    end
    return best, best_value
end

local function action_for(view, analysis, key)
    if key == "fold" then
        return { type = "fold" }
    end
    if key == "call" then
        return { type = view.legal.check and "check" or "call" }
    end
    local legal = view.legal
    if legal.bet then
        return { type = "bet", amount = analysis.raise.total }
    end
    return legal.raise and { type = "raise", amount = analysis.raise.total } or { type = "all_in" }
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
    if action.type == "fold" then
        return "fold"
    end
    return AGGRESSIVE[action.type] and "raise" or "call"
end

-- Equity from a limited simulation carries an error, so a loss smaller than two standard errors of
-- that equity is not counted against the player.
local function adjusted_loss(analysis, view, loss)
    local noise = NOISE_SIGMAS * analysis.stderr * (analysis.pot + view.to_call)
    return math.max(0, loss - noise) / view.blinds.big
end

-- Taking a passive line when a bet or raise was better can only be "questionable". The raise value
-- leans on an estimated fold rate, so it is not a fact solid enough to call a mistake.
local function verdict_for(chosen_key, best, loss_bb)
    if loss_bb <= GOOD_LOSS_BB then
        return "good"
    end
    if loss_bb <= MISTAKE_LOSS_BB or (chosen_key == "call" and best == "raise") then
        return "questionable"
    end
    return "mistake"
end

local function judge(view, analysis, action)
    local chosen_key = key_of(action)
    local best, best_value = best_key(analysis.ev, view.blinds.big)
    local chosen_value = analysis.ev[chosen_key]
    local loss = math.max(0, best_value - chosen_value)
    local verdict = verdict_for(chosen_key, best, adjusted_loss(analysis, view, loss))
    return {
        verdict = verdict, best = best, loss = loss, chosen_ev = chosen_value, best_ev = best_value,
        kind = action.type,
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
    local sized = acted.action == "bet" or acted.action == "raise"
    return { type = acted.action, amount = sized and acted.to or nil }
end

local function review_frame(frame, record, seat, rng, clock, budget_ms)
    local view = view_of.for_seat(frame.before, seat, record.roster)
    local action = chosen_action(frame.acted)
    local analysis, err = ev.analyze(view, rng, clock, budget_ms, action.amount)
    if not analysis then
        return nil, err
    end
    return review_of(view, analysis, action)
end

function analyze.review(hand_record, seat, rng, clock, budget_ms)
    local frames, err = replay.frames(hand_record.events)
    if not frames then
        return nil, err
    end
    local reviews = {}
    for _, frame in ipairs(frames) do
        if frame.acted and frame.acted.seat == seat then
            local review, review_err = review_frame(frame, hand_record, seat, rng, clock, budget_ms)
            if not review then
                return nil, review_err
            end
            reviews[#reviews + 1] = review
        end
    end
    return reviews
end

return analyze
