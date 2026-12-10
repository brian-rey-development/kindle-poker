local cards = require("poker/core/cards")
local equity_showdown = require("poker/core/equity_showdown")
local equity_tally = require("poker/core/equity_tally")
local rng_module = require("poker/core/rng")

local equity_sampling = {}

local draw_below, next_float = rng_module.draw_below, rng_module.next_float
local record, showdown = equity_tally.record, equity_showdown.of
local BOARD_SIZE = cards.BOARD_SIZE

local BATCH_SIZE = 64
local MAX_RESTARTS = 1000

local function pick_hand(source, rng)
    local cum = source.cum
    local target = next_float(rng) * source.total
    local lo, hi = 1, source.n
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if cum[mid] > target then
            hi = mid
        else
            lo = mid + 1
        end
    end
    return source.c1[lo], source.c2[lo]
end

local function draw_live(p, rng)
    local live, stamps, stamp = p.live, p.stamps, p.stamp
    while true do
        local card = live[draw_below(rng, p.live_size)]
        if stamps[card] ~= stamp then
            stamps[card] = stamp
            return card
        end
    end
end

local function deal_ranged(p, rng)
    local stamps, stamp = p.stamps, p.stamp
    for k = 1, #p.ranged do
        local i = p.ranged[k]
        local c1, c2 = pick_hand(p.sources[i], rng)
        if stamps[c1] == stamp or stamps[c2] == stamp then
            return false
        end
        stamps[c1], stamps[c2] = stamp, stamp
        p.opp1[i], p.opp2[i] = c1, c2
    end
    return true
end

local function deal_random(p, rng)
    for k = 1, #p.randoms do
        local i = p.randoms[k]
        p.opp1[i], p.opp2[i] = draw_live(p, rng), draw_live(p, rng)
    end
    for slot = p.board_fixed + 1, BOARD_SIZE do
        p.board[slot] = draw_live(p, rng)
    end
end

local function deal_once(p, rng)
    p.stamp = p.stamp + 1
    if not deal_ranged(p, rng) then
        return false
    end
    deal_random(p, rng)
    return true
end

-- A conflict between two range hands restarts the whole deal, which keeps the joint
-- distribution proportional to the product of the weights.
local function deal_sample(p, rng)
    for _ = 1, MAX_RESTARTS do
        if deal_once(p, rng) then
            return true
        end
    end
    return false
end

function equity_sampling.run_batch(p, rng, acc)
    for _ = 1, BATCH_SIZE do
        if not deal_sample(p, rng) then
            return false
        end
        record(acc, 1, showdown(p))
    end
    return true
end

return equity_sampling
