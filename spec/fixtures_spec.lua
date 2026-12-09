local fixture = require("fixtures/hand_headsup")

describe("hand_headsup fixture", function()
    it("conserves chips from the first stacks to the last", function()
        local start, finish = 0, 0
        for _, s in ipairs(fixture.events[1].stacks) do start = start + s end
        for _, s in ipairs(fixture.events[#fixture.events].stacks) do finish = finish + s end
        assert.are.equal(start, finish)
    end)

    it("holds 48 undealt cards before the flop", function()
        assert.are.equal(48, #fixture.preflop_hero_to_act.deck)
    end)
end)
