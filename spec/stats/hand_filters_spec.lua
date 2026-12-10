local hand_filters = require("poker/stats/hand_filters")

local BIG_BLIND = 50

local function summary(net, extra)
    local out = { net = net, big_blind = BIG_BLIND }
    for key, value in pairs(extra or {}) do out[key] = value end
    return out
end

describe("hand filters", function()
    it("keeps winners, big losses, doubtful and saved hands apart", function()
        local list = {
            summary(100), summary(-hand_filters.BIG_LOSS_BLINDS * BIG_BLIND), summary(-1, { flagged = true }),
            summary(5, { bookmarked = true }),
        }
        assert.are.equal(2, #hand_filters.apply(list, "won"))
        assert.are.equal(1, #hand_filters.apply(list, "big_loss"))
        assert.are.equal(1, #hand_filters.apply(list, "doubtful"))
        assert.are.equal(1, #hand_filters.apply(list, "saved"))
        assert.are.equal(4, #hand_filters.apply(list, hand_filters.ALL))
    end)

    it("stops at the row limit", function()
        local list = {}
        for index = 1, hand_filters.ROW_LIMIT + 10 do list[index] = summary(index) end
        assert.are.equal(hand_filters.ROW_LIMIT, #hand_filters.apply(list, "won"))
    end)

    it("offers the doubtful filter only once a hand was reviewed", function()
        assert.are.same({ "all", "won", "big_loss", "saved" }, hand_filters.available({ summary(1) }))
        assert.are.same({ "all", "won", "big_loss", "doubtful", "saved" },
            hand_filters.available({ summary(1, { flagged = false }) }))
    end)

    it("knows its own names", function()
        assert.is_true(hand_filters.is_known("won"))
        assert.is_false(hand_filters.is_known("nope"))
    end)
end)
