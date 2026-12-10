local facts = require("poker/stats/facts")
local util = require("poker/core/util")
local verdicts = require("poker/core/verdicts")

local metrics = {}


local function ratio(numerator, denominator)
    return denominator > 0 and numerator / denominator or 0
end

local function is_human(roster, seat)
    for _, info in ipairs(roster or {}) do
        if info.seat == seat then
            return info.profile_id == nil and info.character_id == nil
        end
    end
    return false
end

local function reviewed_decisions(record, seat)
    local decisions, good = 0, 0
    if not is_human(record.roster, seat) then
        return decisions, good
    end
    for _, decision in ipairs(record.review or {}) do
        decisions = decisions + 1
        good = good + (decision.verdict == verdicts.GOOD and 1 or 0)
    end
    return decisions, good
end

-- What one recorded hand adds to the totals of a seat, or nil when the seat was not dealt in.
function metrics.delta(record, seat)
    local f = seat and facts.summarize(record.events, seat)
    if not (f and f.dealt) then
        return nil
    end
    local decisions, good = reviewed_decisions(record, seat)
    return {
        hands = 1,
        vpip = f.vpip and 1 or 0,
        pfr = f.pfr and 1 or 0,
        aggressive = f.aggressive,
        calls = f.calls,
        saw_flop = f.saw_flop and 1 or 0,
        showdowns = (f.saw_flop and f.showdown) and 1 or 0,
        big_blinds_won = ratio(f.net, f.big_blind or 0),
        decisions = decisions,
        good = good,
    }
end

local function blank_totals()
    return {
        hands = 0, vpip = 0, pfr = 0, aggressive = 0, calls = 0, saw_flop = 0, showdowns = 0,
        big_blinds_won = 0, decisions = 0, good = 0,
    }
end

local function totals_of(records, seat_of, delta_of)
    local totals = blank_totals()
    for _, record in ipairs(records) do
        local delta = delta_of(record, seat_of(record))
        for key, value in pairs(delta or {}) do
            totals[key] = totals[key] + value
        end
    end
    return totals
end

local function fixed_seat(seat)
    return function()
        return seat
    end
end

local function seat_of_character(character_id)
    return function(record)
        for _, info in ipairs(record.roster or {}) do
            if info.character_id == character_id then
                return info.seat
            end
        end
    end
end

local function rates_of(t)
    return {
        hands = t.hands,
        vpip = ratio(t.vpip, t.hands),
        pfr = ratio(t.pfr, t.hands),
        af = t.aggressive / math.max(t.calls, 1),
        wtsd = ratio(t.showdowns, t.saw_flop),
    }
end

-- af is aggressive actions over calls after the flop. Without any call it is the raw count of
-- aggressive actions, which keeps it finite. coach_accuracy is nil until a review exists.
-- delta_of lets a cache stand in for metrics.delta.
function metrics.compute(hand_records, seat, delta_of)
    local t = totals_of(hand_records, fixed_seat(seat), delta_of or metrics.delta)
    local out = rates_of(t)
    out.bb_per_100 = ratio(t.big_blinds_won, t.hands) * util.PER_HUNDRED
    out.coach_accuracy = t.decisions > 0 and t.good / t.decisions or nil
    out.reviewed_decisions = t.decisions
    return out
end

-- What the player could read about one character from the recorded hands, which only holds actions
-- the player saw. Hands the character was not dealt into do not count.
function metrics.observed(hand_records, character_id, delta_of)
    return rates_of(totals_of(hand_records, seat_of_character(character_id), delta_of or metrics.delta))
end

return metrics
