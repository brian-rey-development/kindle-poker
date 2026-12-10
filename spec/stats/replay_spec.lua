local demo_records = require("support/demo/records")
local replay = require("poker/stats/replay")

local HERO = 1

describe("replay", function()
    local record = demo_records.hand_record()

    it("walks the hand street by street with the pot at the close of each one", function()
        local run = replay.build(record, HERO)
        assert.are.equal(4, #run.streets)
        assert.are.same({ 350, 1550, 1550, 2450 }, {
            run.streets[1].pot, run.streets[2].pot, run.streets[3].pot, run.streets[4].pot })
        assert.are.equal(3, #run.streets[2].board)
        assert.are.equal(-750, run.net)
        assert.are.equal(50, run.big_blind)
    end)

    it("does not share a board between streets", function()
        local run = replay.build(record, HERO)
        assert.are.equal(0, #run.streets[1].board)
        assert.are.equal(3, #run.streets[2].board)
        assert.are.equal(4, #run.streets[3].board)
    end)

    it("answers the net result only for a hand that started and ended", function()
        assert.are.equal(-750, replay.net(record.events, HERO))
        local unfinished = { record.events[1] }
        assert.is_nil(replay.net(unfinished, HERO))
        assert.is_nil(replay.net({}, HERO))
    end)

    it("tells a hand without a review from a review without doubts", function()
        assert.is_nil(replay.flagged({ events = {} }))
        assert.is_false(replay.flagged({ review = { { verdict = "good" } } }))
        assert.is_true(replay.flagged({ review = { { verdict = "good" }, { verdict = "mistake" } } }))
    end)

    it("groups the reviews by street", function()
        local by_street = replay.reviews_by_street({ review = { { street = "flop" }, { street = "flop" } } })
        assert.are.equal(2, #by_street.flop)
    end)
end)
