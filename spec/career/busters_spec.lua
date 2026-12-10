local busters = require("poker/career/busters")

describe("busters", function()
    it("names the character who busted the player most often", function()
        assert.are.same({ "ch_002", 4 }, { busters.top({ ch_002 = 4, ch_004 = 2 }) })
    end)

    it("breaks a tie by the lowest id", function()
        assert.are.same({ "ch_001", 3 }, { busters.top({ ch_002 = 3, ch_001 = 3 }) })
    end)

    it("answers nothing for a career nobody busted", function()
        assert.is_nil(busters.top({}))
        assert.is_nil(busters.top(nil))
    end)
end)
