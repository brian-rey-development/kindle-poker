local bit = require("bit")
local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")

local strength = {}

local band, bor, lshift, rshift = bit.band, bit.bor, bit.lshift, bit.rshift

local RANK_COUNT = 13
local MASK_COUNT = 8192
local WHEEL_MASK = 0x100F
local FULL_BOARD = 5
local FLUSH_DRAW_OUTS = 9
local FLUSH_DRAW_SIZE = 4
local OUTS_PER_STRAIGHT_RANK = 4
local MAX_OUTS = 15
local OUT_VALUE = { [2] = 0.04, [1] = 0.022 }
local CACHE_SIZE = 4

local has_straight = {}
local cache, cache_order = {}, {}

local function build_straight_table()
    for mask = 0, MASK_COUNT - 1 do
        local run = band(mask, rshift(mask, 1), rshift(mask, 2), rshift(mask, 3), rshift(mask, 4))
        has_straight[mask] = run ~= 0 or band(mask, WHEEL_MASK) == WHEEL_MASK
    end
end

local function straight_outs(mask)
    if has_straight[mask] then
        return 0
    end
    local outs = 0
    for rank = 0, RANK_COUNT - 1 do
        local rank_bit = lshift(1, rank)
        if band(mask, rank_bit) == 0 and has_straight[bor(mask, rank_bit)] then
            outs = outs + OUTS_PER_STRAIGHT_RANK
        end
    end
    return outs
end

local function board_info(board)
    local info = { size = #board, on_board = {}, suits = { [0] = 0, 0, 0, 0 }, mask = 0, memo = {} }
    for _, card in ipairs(board) do
        local suit = cards.suit(card)
        info.on_board[card] = true
        info.suits[suit] = info.suits[suit] + 1
        info.mask = bor(info.mask, lshift(1, cards.rank(card)))
    end
    info.outs = straight_outs(info.mask)
    return info
end

local function score(hand, board, size, c1, c2)
    if size == FULL_BOARD then
        return evaluator.evaluate7(c1, c2, board[1], board[2], board[3], board[4], board[5])
    end
    hand[size + 1], hand[size + 2] = c1, c2
    return evaluator.evaluate(hand)
end

local function hand_values(board, info)
    local values, hand = {}, { unpack(board) }
    for index = 1, combos.COUNT do
        local c1, c2 = combos.cards(index)
        if not info.on_board[c1] and not info.on_board[c2] then
            values[index] = score(hand, board, info.size, c1, c2)
        end
    end
    return values
end

local function percentiles(values)
    local sorted = {}
    for _, value in pairs(values) do
        sorted[#sorted + 1] = value
    end
    table.sort(sorted)
    local total, mid_of, first = #sorted, {}, 1
    for i = 1, total do
        if i == total or sorted[i + 1] ~= sorted[i] then
            mid_of[sorted[i]] = (first + i) / 2 / total
            first = i + 1
        end
    end
    local pct = {}
    for index, value in pairs(values) do
        pct[index] = mid_of[value]
    end
    return pct
end

local function flush_draw_outs(c1, c2, suits)
    local s1, s2 = cards.suit(c1), cards.suit(c2)
    local shared = s1 == s2 and 1 or 0
    if suits[s1] + 1 + shared == FLUSH_DRAW_SIZE or (shared == 0 and suits[s2] + 1 == FLUSH_DRAW_SIZE) then
        return FLUSH_DRAW_OUTS
    end
    return 0
end

-- At most 91 masks occur on a board, so the 13-rank scan is memoised per analysis.
local function straight_draw_outs(c1, c2, info)
    local mask = bor(info.mask, lshift(1, cards.rank(c1)), lshift(1, cards.rank(c2)))
    local outs = info.memo[mask]
    if not outs then
        outs = math.max(0, straight_outs(mask) - info.outs)
        info.memo[mask] = outs
    end
    return outs
end

local function draw_equity(c1, c2, info)
    local outs = flush_draw_outs(c1, c2, info.suits) + straight_draw_outs(c1, c2, info)
    return math.min(MAX_OUTS, outs) * OUT_VALUE[FULL_BOARD - info.size]
end

local function draw_values(values, info)
    local draw = {}
    for index in pairs(values) do
        local c1, c2 = combos.cards(index)
        draw[index] = draw_equity(c1, c2, info)
    end
    return draw
end

local function analyze(board)
    local info = board_info(board)
    local values = hand_values(board, info)
    local draw = info.size < FULL_BOARD and draw_values(values, info) or {}
    return { pct = percentiles(values), draw = draw }
end

local function remember(key, result)
    cache[key] = result
    cache_order[#cache_order + 1] = key
    if #cache_order > CACHE_SIZE then
        cache[table.remove(cache_order, 1)] = nil
    end
end

-- Made-hand percentile (1 is the nuts) and draw equity of every combo on this board, cached across calls.
function strength.for_board(board)
    local key = table.concat(board, ",")
    local hit = cache[key]
    if hit then
        return hit
    end
    local result = analyze(board)
    remember(key, result)
    return result
end

-- Chance of completing a flush or straight draw by the river, without analysing the whole board.
function strength.draw_of(board, hole)
    if #board >= FULL_BOARD then
        return 0
    end
    return draw_equity(hole[1], hole[2], board_info(board))
end

build_straight_table()

return strength
