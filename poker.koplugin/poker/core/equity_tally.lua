local evaluator = require("poker/core/evaluator")

local equity_tally = {}

local evaluate7 = evaluator.evaluate7

function equity_tally.new()
    return { n = 0, weight = 0, sum = 0, sumsq = 0, win = 0, tie = 0 }
end

function equity_tally.showdown(p)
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

function equity_tally.record(acc, weight, share, tied)
    acc.n = acc.n + 1
    acc.weight = acc.weight + weight
    acc.sum = acc.sum + weight * share
    acc.sumsq = acc.sumsq + weight * share * share
    if share == 1 then
        acc.win = acc.win + weight
    elseif tied then
        acc.tie = acc.tie + weight
    end
end

function equity_tally.stderr_of(acc)
    local mean = acc.sum / acc.weight
    local variance = math.max(0, acc.sumsq / acc.weight - mean * mean)
    return math.sqrt(variance / acc.n)
end

function equity_tally.finish(acc, exact)
    return {
        equity = acc.sum / acc.weight, win = acc.win / acc.weight, tie = acc.tie / acc.weight,
        samples = acc.n, stderr = not exact and equity_tally.stderr_of(acc) or 0, exact = exact,
    }
end

return equity_tally
