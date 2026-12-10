local combo_index = require("support/combo_index")
local combos = require("poker/core/combos")
local preflop = require("poker/ai/preflop")

describe("preflop.ranked_classes", function()
    it("lists every class once, strongest first, with ties broken by class index", function()
        for behind = 1, 5 do
            local order, seen = preflop.ranked_classes(behind), {}
            assert.are.equal(combos.CLASS_COUNT, #order)
            for position, class in ipairs(order) do
                assert.is_nil(seen[class])
                seen[class] = true
                local previous = order[position - 1]
                if previous then
                    local gain = preflop.equity(previous, behind) - preflop.equity(class, behind)
                    assert.is_true(gain > 0 or (gain == 0 and previous < class))
                end
            end
        end
    end)

    it("puts pocket aces first heads up", function()
        assert.are.equal(combo_index.class("AA"), preflop.ranked_classes(1)[1])
    end)
end)
