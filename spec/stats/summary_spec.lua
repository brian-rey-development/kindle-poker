local fixture = require("fixtures/hand_headsup")
local hand_events = require("support/hand_events")
local hand_record = require("poker/stats/hand_record")
local metrics = require("poker/stats/metrics")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CALL, BET = action_kinds.FOLD, action_kinds.CALL, action_kinds.BET
local RAISE = action_kinds.RAISE

local SUMMARY_MODULE = "poker/stats/summary"
local HERO, BOT = 1, 2
local BIG_BLIND = 50
local RECORD_COUNT = 40
local CHARACTER = "rival"

local acted = hand_events.acted

local function hand(index)
    local net = (index % 5 - 2) * BIG_BLIND
    local events = {
        { type = "hand_started", hand_number = index, button = 1, stacks = { 10000, 10000 },
            config = { seats = 2, small_blind = 25, big_blind = BIG_BLIND, ante = 0 } },
        { type = "hole_dealt", seat = HERO, cards = { 2, 3 } },
        { type = "hole_dealt", seat = BOT, cards = { 6, 7 } },
        acted(index % 2 == 0 and HERO or BOT, index % 3 == 0 and RAISE or CALL, 100),
        { type = "street_dealt", street = "flop", cards = { 0, 4, 8 } },
        acted(BOT, BET, 100), acted(HERO, index % 4 == 0 and FOLD or CALL, 100),
        { type = "shown", seat = HERO, cards = { 2, 3 }, hand_value = 1 },
        { type = "hand_ended", stacks = { 10000 + net, 10000 - net } },
    }
    return { version = 1, id = index, hand_number = index, mode = "cash", events = events,
        roster = { { seat = HERO, name = "Vos" }, { seat = BOT, name = "Bot", character_id = CHARACTER } },
        review = index % 2 == 0 and { { street = "flop", verdict = "good" }, { verdict = "mistake" } } or nil }
end

local function fresh_summary()
    package.loaded[SUMMARY_MODULE] = nil
    return require(SUMMARY_MODULE)
end

local function realistic_records()
    local records = { fixture.hand_record }
    for index = 1, RECORD_COUNT do
        records[#records + 1] = hand(index)
    end
    return records
end

describe("stats summary", function()
    it("gives the same numbers as the uncached metrics", function()
        local records, summary = realistic_records(), fresh_summary()
        assert.are.same(metrics.compute(records, HERO), summary.compute(records, HERO))
        assert.are.same(metrics.observed(records, CHARACTER), summary.observed(records, CHARACTER))
    end)

    it("follows the history as it grows and turns over", function()
        local records, summary = realistic_records(), fresh_summary()
        summary.compute(records, HERO)
        records[#records + 1] = hand(RECORD_COUNT + 1)
        assert.are.same(metrics.compute(records, HERO), summary.compute(records, HERO))
        table.remove(records, 1)
        records[#records + 1] = hand(RECORD_COUNT + 2)
        assert.are.same(metrics.compute(records, HERO), summary.compute(records, HERO))
    end)

    it("replays each hand once and then answers from memory", function()
        local records, summary = realistic_records(), fresh_summary()
        local calls, original = 0, metrics.delta
        metrics.delta = function(...)
            calls = calls + 1
            return original(...)
        end
        summary.compute(records, HERO)
        summary.compute(records, HERO)
        summary.compute({ records[1], records[2] }, HERO)
        metrics.delta = original
        assert.are.equal(#records, calls)
    end)

    it("hands out copies so a caller cannot corrupt the cache", function()
        local records, summary = realistic_records(), fresh_summary()
        summary.compute(records, HERO).vpip = -1
        assert.are.same(metrics.compute(records, HERO), summary.compute(records, HERO))
    end)

    it("counts a review attached to the last hand by saving a copy", function()
        local records, summary = realistic_records(), fresh_summary()
        summary.compute(records, HERO)
        records[#records] = hand_record.with_review(records[#records], { { verdict = "good", street = "flop" } })
        assert.are.same(metrics.compute(records, HERO), summary.compute(records, HERO))
    end)
end)
