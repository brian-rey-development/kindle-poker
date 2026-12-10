local bit = require("bit")
local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")

local strength = {}

local band, bor, lshift, rshift = bit.band, bit.bor, bit.lshift, bit.rshift
local floor = math.floor
local evaluate, evaluate7 = evaluator.evaluate, evaluator.evaluate7
local combo_cards, COMBO_COUNT = combos.cards, combos.COUNT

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
local INDEX_STRIDE = 2048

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

local function board_info(board, size)
    local info = { size = size, on_board = {}, suits = { [0] = 0, 0, 0, 0 }, mask = 0, memo = {} }
    for i = 1, size do
        local card = board[i]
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
        return evaluate7(c1, c2, board[1], board[2], board[3], board[4], board[5])
    end
    hand[size + 1], hand[size + 2] = c1, c2
    return evaluate(hand)
end

local function hand_values(board, info)
    local values, hand, size, on_board = {}, {}, info.size, info.on_board
    for i = 1, size do
        hand[i] = board[i]
    end
    for index = 1, COMBO_COUNT do
        local c1, c2 = combo_cards(index)
        values[index] = not (on_board[c1] or on_board[c2]) and score(hand, board, size, c1, c2)
    end
    return values
end

local function ranked_keys(values)
    local keys, total = {}, 0
    for index = 1, COMBO_COUNT do
        local value = values[index]
        if value then
            total = total + 1
            keys[total] = value * INDEX_STRIDE + index
        end
    end
    table.sort(keys)
    return keys, total
end

local function fill_group(pct, keys, first, last, mid)
    for position = first, last do
        pct[keys[position] % INDEX_STRIDE] = mid
    end
end

local function percentiles(values)
    local keys, total = ranked_keys(values)
    local pct = {}
    for index = 1, COMBO_COUNT do
        pct[index] = false
    end
    local first = 1
    for i = 1, total do
        local value = floor(keys[i] / INDEX_STRIDE)
        if i == total or floor(keys[i + 1] / INDEX_STRIDE) ~= value then
            fill_group(pct, keys, first, i, (first + i) / 2 / total)
            first = i + 1
        end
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
    for index = 1, COMBO_COUNT do
        local c1, c2 = combo_cards(index)
        draw[index] = values[index] and draw_equity(c1, c2, info) or 0
    end
    return draw
end

local function analyze(board, size)
    local info = board_info(board, size)
    local values = hand_values(board, info)
    local draw = size < FULL_BOARD and draw_values(values, info) or {}
    return { pct = percentiles(values), draw = draw }
end

local function remember(key, result)
    cache[key] = result
    cache_order[#cache_order + 1] = key
    if #cache_order > CACHE_SIZE then
        cache[table.remove(cache_order, 1)] = nil
    end
end

-- The cached analysis of the first `size` cards of `board`, or nil when it has not been worked out yet.
function strength.peek(board, size)
    return cache[table.concat(board, ",", 1, size)]
end

-- Made-hand percentile (1 is the nuts, false for a combo that holds a board card) and draw equity of every
-- combo on the first `size` cards of `board` (all of it by default), cached across calls.
function strength.for_board(board, size)
    size = size or #board
    local key = table.concat(board, ",", 1, size)
    local hit = cache[key]
    if hit then
        return hit
    end
    local result = analyze(board, size)
    remember(key, result)
    return result
end

-- Chance of completing a flush or straight draw by the river, without analysing the whole board.
function strength.draw_of(board, hole)
    if #board >= FULL_BOARD then
        return 0
    end
    return draw_equity(hole[1], hole[2], board_info(board, #board))
end

build_straight_table()

return strength
