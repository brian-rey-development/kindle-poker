local fixture = require("fixtures/hand_headsup")
local hand_events = require("support/hand_events")
local hand_row = require("poker/stats/hand_row")
local metrics = require("poker/stats/metrics")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE = action_kinds.BET, action_kinds.RAISE

local HERO, BOT = 1, 2
local BIG_BLIND = 50
local EPSILON = 1e-9

local acted = hand_events.acted

local function flop()
    return { type = "street_dealt", street = "flop", cards = { 0, 4, 8 } }
end

local function shown(seat)
    return { type = "shown", seat = seat, cards = { 1, 5 }, hand_value = 1 }
end

local function hand(spec)
    local events = {
        { type = "hand_started", hand_number = 1, button = 1, stacks = { 10000, 10000 },
            config = { seats = 2, small_blind = 25, big_blind = BIG_BLIND, ante = 0 } },
        { type = "hole_dealt", seat = HERO, cards = { 2, 3 } },
        { type = "hole_dealt", seat = BOT, cards = { 6, 7 } },
    }
    for _, event in ipairs(spec.events) do
        events[#events + 1] = event
    end
    events[#events + 1] = { type = "hand_ended", stacks = { 10000 + spec.net, 10000 - spec.net } }
    return { version = 1, hand_number = 1, mode = "cash", events = events,
        roster = { { seat = HERO, name = "Vos" }, { seat = BOT, name = "Bot", profile_id = "tag" } },
        review = spec.review }
end

local function review(verdicts)
    local out = {}
    for i, verdict in ipairs(verdicts) do
        out[i] = { street = "preflop", verdict = verdict }
    end
    return out
end

local FOLDS_PREFLOP = hand({ events = { acted(HERO, FOLD), acted(BOT, CHECK) }, net = -25 })
local CALLS_TO_SHOWDOWN = hand({
    net = -300,
    review = review({ "good", "mistake" }),
    events = {
        acted(HERO, CALL, 50), acted(BOT, CHECK), flop(), acted(BOT, BET, 100), acted(HERO, CALL, 100),
        shown(HERO), shown(BOT),
    },
})
local FOLDS_TO_RAISE = hand({
    net = -50,
    events = { acted(BOT, RAISE, 100), acted(HERO, FOLD) },
})

local function rows_of(records)
    local rows = {}
    for index, record in ipairs(records) do
        rows[index] = hand_row.row_of(record)
    end
    return rows
end

local function compute(records)
    return metrics.compute(rows_of(records))
end

describe("metrics", function()
    it("counts voluntary and raising preflop hands per hand dealt", function()
        local records = { fixture.hand_record, FOLDS_PREFLOP, CALLS_TO_SHOWDOWN, FOLDS_TO_RAISE }
        local result = compute(records)
        assert.are.equal(4, result.hands)
        assert.are.equal(2 / 4, result.vpip)
        assert.are.equal(1 / 4, result.pfr)
    end)

    it("computes aggression after the flop and showdown rate over flops seen", function()
        local result = compute({ fixture.hand_record, FOLDS_PREFLOP, CALLS_TO_SHOWDOWN })
        assert.are.equal(1 / 1, result.af)
        assert.are.equal(1 / 2, result.wtsd)
    end)

    it("measures winnings in the big blind of each hand", function()
        local records = { fixture.hand_record, CALLS_TO_SHOWDOWN }
        local result = compute(records)
        local expected = ((150 / BIG_BLIND) + (-300 / BIG_BLIND)) / 2 * 100
        assert.is_true(math.abs(result.bb_per_100 - expected) < EPSILON)
    end)

    it("takes accuracy from stored reviews without any recomputation", function()
        local result = compute({ fixture.hand_record, CALLS_TO_SHOWDOWN })
        assert.are.equal(3 / 4, result.coach_accuracy)
        assert.are.equal(4, result.reviewed_decisions)
    end)

    it("has no accuracy before any review and stays finite with no hands", function()
        local empty = compute({})
        assert.are.equal(0, empty.hands)
        assert.are.equal(0, empty.bb_per_100)
        assert.are.equal(0, empty.af)
        assert.is_nil(empty.coach_accuracy)
        assert.is_nil(compute({ FOLDS_PREFLOP }).coach_accuracy)
    end)

    it("ignores hands where the seat was not dealt in", function()
        local sitting_out = hand({ events = {}, net = 0 })
        sitting_out.events[2] = { type = "hole_dealt", seat = BOT, cards = { 6, 7 } }
        table.remove(sitting_out.events, 3)
        assert.are.equal(0, compute({ sitting_out }).hands)
    end)

    it("reads one character over the hands that character was dealt into", function()
        local seated = hand({ events = { acted(HERO, FOLD), acted(BOT, RAISE, 100) }, net = -25 })
        seated.roster[BOT] = { seat = BOT, name = "Bot", character_id = "ch_007" }
        local result = metrics.observed(rows_of({ seated, FOLDS_PREFLOP }), "ch_007")
        assert.are.equal(1, result.hands)
        assert.are.equal(1, result.pfr)
        assert.are.equal(0, metrics.observed(rows_of({ seated }), "ch_100").hands)
    end)
end)
