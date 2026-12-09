local facts = require("poker/stats/facts")

local metrics = {}

local PER_HUNDRED = 100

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

local function add_reviews(totals, record, seat)
    if not is_human(record.roster, seat) then
        return
    end
    for _, decision in ipairs(record.review or {}) do
        totals.decisions = totals.decisions + 1
        totals.good = totals.good + (decision.verdict == "good" and 1 or 0)
    end
end

local function add_hand(totals, f)
    totals.hands = totals.hands + 1
    totals.vpip = totals.vpip + (f.vpip and 1 or 0)
    totals.pfr = totals.pfr + (f.pfr and 1 or 0)
    totals.aggressive = totals.aggressive + f.aggressive
    totals.calls = totals.calls + f.calls
    totals.saw_flop = totals.saw_flop + (f.saw_flop and 1 or 0)
    totals.showdowns = totals.showdowns + (f.saw_flop and f.showdown and 1 or 0)
    totals.big_blinds_won = totals.big_blinds_won + ratio(f.net, f.big_blind or 0)
end

local function blank_totals()
    return {
        hands = 0, vpip = 0, pfr = 0, aggressive = 0, calls = 0, saw_flop = 0, showdowns = 0,
        big_blinds_won = 0, decisions = 0, good = 0,
    }
end

local function totals_of(records, seat_of)
    local totals = blank_totals()
    for _, record in ipairs(records) do
        local seat = seat_of(record)
        local f = seat and facts.summarize(record.events, seat)
        if f and f.dealt then
            add_hand(totals, f)
            add_reviews(totals, record, seat)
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
function metrics.compute(hand_records, seat)
    local t = totals_of(hand_records, fixed_seat(seat))
    local out = rates_of(t)
    out.bb_per_100 = ratio(t.big_blinds_won, t.hands) * PER_HUNDRED
    out.coach_accuracy = t.decisions > 0 and t.good / t.decisions or nil
    out.reviewed_decisions = t.decisions
    return out
end

-- What the player could read about one character from the recorded hands, which only holds actions
-- the player saw. Hands the character was not dealt into do not count.
function metrics.observed(hand_records, character_id)
    return rates_of(totals_of(hand_records, seat_of_character(character_id)))
end

return metrics
