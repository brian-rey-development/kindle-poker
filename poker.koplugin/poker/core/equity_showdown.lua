local evaluator = require("poker/core/evaluator")

local equity_showdown = {}

local evaluate7 = evaluator.evaluate7

function equity_showdown.of(p)
    local b = p.board
    local hero = evaluate7(p.hero1, p.hero2, b[1], b[2], b[3], b[4], b[5])
    local ties = 0
    for i = 1, p.count do
        local value = evaluate7(p.opp1[i], p.opp2[i], b[1], b[2], b[3], b[4], b[5])
        if value > hero then
            return 0, false
        end
        if value == hero then
            ties = ties + 1
        end
    end
    if ties == 0 then
        return 1, false
    end
    return 1 / (ties + 1), true
end

return equity_showdown
