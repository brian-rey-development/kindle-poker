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

local function without_zeros(counts)
    for key, value in pairs(counts) do
        if value == 0 then
            counts[key] = nil
        end
    end
    return counts
end

-- What one recorded hand adds to the totals of a seat, or nil when the seat was not dealt in. Zeros are left
-- out, because the history saves this for every seat of every hand.
function metrics.counts(record, seat)
    local f = facts.summarize(record.events, seat)
    if not f.dealt then
        return nil
    end
    local decisions, good = reviewed_decisions(record, seat)
    return without_zeros({
        vpip = f.vpip and 1 or 0,
        pfr = f.pfr and 1 or 0,
        aggressive = f.aggressive,
        calls = f.calls,
        saw_flop = f.saw_flop and 1 or 0,
        showdowns = (f.saw_flop and f.showdown) and 1 or 0,
        decisions = decisions,
        good = good,
    })
end

local function blank_totals()
    return {
        hands = 0, vpip = 0, pfr = 0, aggressive = 0, calls = 0, saw_flop = 0, showdowns = 0,
        decisions = 0, good = 0,
    }
end

local function totals_of(rows, counts_of)
    local totals = blank_totals()
    for _, row in ipairs(rows) do
        local counts = counts_of(row)
        if counts then
            totals.hands = totals.hands + 1
            for key, value in pairs(counts) do
                totals[key] = totals[key] + value
            end
        end
    end
    return totals
end

local function hero_counts(row)
    return row.hero
end

-- Each hand counts in its own big blind.
local function big_blinds_won(rows)
    local won = 0
    for _, row in ipairs(rows) do
        if row.hero then
            won = won + ratio(row.summary.net, row.summary.big_blind or 0)
        end
    end
    return won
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

-- The hero's numbers over rows of poker/stats/hand_row. af is aggressive actions over calls after the flop.
-- Without any call it is the raw count of aggressive actions, which keeps it finite. coach_accuracy is nil
-- until a review exists.
function metrics.compute(rows)
    local t = totals_of(rows, hero_counts)
    local out = rates_of(t)
    out.bb_per_100 = ratio(big_blinds_won(rows), t.hands) * util.PER_HUNDRED
    out.coach_accuracy = t.decisions > 0 and t.good / t.decisions or nil
    out.reviewed_decisions = t.decisions
    return out
end

-- What the player could read about one character from the recorded hands, which only holds actions
-- the player saw. Hands the character was not dealt into do not count.
function metrics.observed(rows, character_id)
    return rates_of(totals_of(rows, function(row)
        return row.rivals[character_id]
    end))
end

return metrics
