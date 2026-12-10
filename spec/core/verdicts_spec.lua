local verdicts = require("poker/core/verdicts")

describe("verdicts", function()
    it("keeps the strings that saved history already holds", function()
        assert.are.same({ GOOD = "good", QUESTIONABLE = "questionable", MISTAKE = "mistake" }, verdicts)
    end)
end)
