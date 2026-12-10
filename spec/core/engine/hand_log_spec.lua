local hand_log = require("poker/core/engine/hand_log")

describe("hand_log.awarded_total", function()
    it("adds up every pot that was awarded", function()
        local events = {
            { type = "rake_taken", amount = 5 },
            { type = "pot_awarded", winners = { 2 }, amount = 100 },
            { type = "pot_awarded", winners = { 1, 3 }, amount = 40 },
        }
        assert.are.equal(140, hand_log.awarded_total(events))
    end)

    it("is nil while no pot was awarded, so a screen can fall back to the live pot", function()
        assert.is_nil(hand_log.awarded_total({ { type = "hand_started" } }))
        assert.is_nil(hand_log.awarded_total({}))
    end)
end)

describe("hand_log.winners", function()
    it("collects every seat that won a share of any pot", function()
        local events = {
            { type = "acted", seat = 1 },
            { type = "pot_awarded", winners = { 2 }, shares = { 100 } },
            { type = "pot_awarded", winners = { 1, 3 }, shares = { 20, 20 } },
        }
        assert.are.same({ [1] = true, [2] = true, [3] = true }, hand_log.winners(events))
    end)

    it("is empty when no pot was awarded", function()
        assert.are.same({}, hand_log.winners({ { type = "hand_started" } }))
        assert.are.same({}, hand_log.winners({}))
    end)
end)
