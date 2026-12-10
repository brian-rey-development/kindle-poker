local kinds = require("poker/core/engine/kinds")

describe("kinds.is_tournament", function()
    it("is true only for a holder of the tournament kind", function()
        assert.is_true(kinds.is_tournament({ kind = kinds.TOURNAMENT }))
        assert.is_false(kinds.is_tournament({ kind = kinds.CASH }))
        assert.is_false(kinds.is_tournament({}))
    end)
end)
