local cards = require("poker/core/cards")
local equity_showdown = require("poker/core/equity_showdown")
local equity_tally = require("poker/core/equity_tally")
local util = require("poker/core/util")

local equity_exact = {}

local record, showdown = equity_tally.record, equity_showdown.of
local BOARD_SIZE, HAND_SIZE = cards.BOARD_SIZE, cards.HAND_SIZE

local function choose(n, k)
    local result = 1
    for i = 1, k do
        result = result * (n - k + i) / i
    end
    return result
end

local function walk_board(p, acc, weight, slot, from)
    if slot > BOARD_SIZE then
        return record(acc, weight, showdown(p))
    end
    local live, stamps, stamp = p.live, p.stamps, p.stamp
    for i = from, p.live_size do
        local card = live[i]
        if stamps[card] ~= stamp then
            stamps[card], p.board[slot] = stamp, card
            walk_board(p, acc, weight, slot + 1, i + 1)
            stamps[card] = 0
        end
    end
end

local function materialize_random(p)
    local source = { c1 = {}, c2 = {}, w = {}, n = 0 }
    for i = 1, p.live_size - 1 do
        for j = i + 1, p.live_size do
            source.n = source.n + 1
            source.c1[source.n], source.c2[source.n], source.w[source.n] = p.live[i], p.live[j], 1
        end
    end
    return source
end

local function walk_opponents(p, acc, weight, i)
    if i > p.count then
        return walk_board(p, acc, weight, p.board_fixed + 1, 1)
    end
    local source, stamps, stamp = p.sources[i], p.stamps, p.stamp
    for k = 1, source.n do
        local c1, c2 = source.c1[k], source.c2[k]
        if stamps[c1] ~= stamp and stamps[c2] ~= stamp then
            stamps[c1], stamps[c2] = stamp, stamp
            p.opp1[i], p.opp2[i] = c1, c2
            walk_opponents(p, acc, weight * source.w[k], i + 1)
            stamps[c1], stamps[c2] = 0, 0
        end
    end
end

function equity_exact.run(p)
    local acc = equity_tally.new()
    for i, source in ipairs(p.sources) do
        p.sources[i] = source.random and materialize_random(p) or source
    end
    p.stamp = p.stamp + 1
    walk_opponents(p, acc, 1, 1)
    if acc.n == 0 then
        return util.fail("no_deals")
    end
    return equity_tally.finish(acc, true)
end

function equity_exact.count_deals(p)
    local deals = choose(p.live_size - HAND_SIZE * p.count, BOARD_SIZE - p.board_fixed)
    for _, source in ipairs(p.sources) do
        deals = deals * (source.random and choose(p.live_size, HAND_SIZE) or source.n)
    end
    return deals
end

return equity_exact
