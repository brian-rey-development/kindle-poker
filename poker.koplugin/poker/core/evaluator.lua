local bit = require("bit")
local cards = require("poker/core/cards")
local hand_value = require("poker/core/hand_value")
local rank_tables = require("poker/core/rank_tables")

local band, bor, bxor, rshift = bit.band, bit.bor, bit.bxor, bit.rshift

local evaluator = {}

local SUIT_COUNT = cards.SUIT_COUNT
local MIN_HAND, MAX_HAND = hand_value.MIN_CARDS, hand_value.MAX_CARDS
local HIGH_CARD, PAIR, TWO_PAIR, TRIPS, STRAIGHT = hand_value.HIGH_CARD, hand_value.PAIR, hand_value.TWO_PAIR,
    hand_value.TRIPS, hand_value.STRAIGHT
local FLUSH, FULL_HOUSE, QUADS, STRAIGHT_FLUSH = hand_value.FLUSH, hand_value.FULL_HOUSE, hand_value.QUADS,
    hand_value.STRAIGHT_FLUSH
local pack = hand_value.pack

local SUIT_BITS = rank_tables.SUIT_BITS
local FLUSH_PROBE = 0x3333
local FLUSH_FLAGS = 0x8888
local NIBBLE_MASK = 0xF

local RANK_BIT, SUIT_INCREMENT = rank_tables.RANK_BIT, rank_tables.SUIT_INCREMENT
local STRAIGHT_HIGH = rank_tables.STRAIGHT_HIGH
local TOP1, TOP2, TOP3, TOP5 = rank_tables.TOP1, rank_tables.TOP2, rank_tables.TOP3, rank_tables.TOP5

function evaluator.has_straight(rank_mask)
    return STRAIGHT_HIGH[rank_mask] ~= 0
end

local function add_rank(card, ones, twos, threes, fours)
    local rank_bit = RANK_BIT[card]
    return bor(ones, rank_bit), bor(twos, band(ones, rank_bit)),
        bor(threes, band(twos, rank_bit)), bor(fours, band(threes, rank_bit))
end

local function pairs_value(ones, twos)
    local top_pair = TOP1[twos]
    if top_pair == 0 then
        return pack(HIGH_CARD, 0, TOP5[ones])
    end
    local two_pairs = TOP2[twos]
    if two_pairs ~= top_pair then
        return pack(TWO_PAIR, two_pairs, TOP1[bxor(ones, two_pairs)])
    end
    return pack(PAIR, top_pair, TOP3[bxor(ones, top_pair)])
end

local function rank_value(ones, twos, threes, fours)
    if fours ~= 0 then
        local quad = TOP1[fours]
        return pack(QUADS, quad, TOP1[bxor(ones, quad)])
    end
    local trips = TOP1[threes]
    if threes ~= 0 and bxor(twos, trips) ~= 0 then
        return pack(FULL_HOUSE, trips, TOP1[bxor(twos, trips)])
    end
    local straight = STRAIGHT_HIGH[ones]
    if straight ~= 0 then
        return pack(STRAIGHT, straight, 0)
    end
    if threes ~= 0 then
        return pack(TRIPS, trips, TOP2[bxor(ones, trips)])
    end
    return pairs_value(ones, twos)
end

local function flush_value(suited_ranks)
    local straight = STRAIGHT_HIGH[suited_ranks]
    if straight ~= 0 then
        return pack(STRAIGHT_FLUSH, straight, 0)
    end
    return pack(FLUSH, 0, TOP5[suited_ranks])
end

local function has_flush(suit_counts)
    return band(suit_counts + FLUSH_PROBE, FLUSH_FLAGS) ~= 0
end

local function flush_suit(suit_counts)
    for suit = 0, SUIT_COUNT - 1 do
        if band(rshift(suit_counts, SUIT_BITS * suit), NIBBLE_MASK) >= MIN_HAND then
            return suit
        end
    end
end

local function suited_bit(card, suit)
    return cards.suit(card) == suit and RANK_BIT[card] or 0
end

function evaluator.evaluate7(c1, c2, c3, c4, c5, c6, c7)
    local ones, twos, threes, fours = add_rank(c1, 0, 0, 0, 0)
    ones, twos, threes, fours = add_rank(c2, ones, twos, threes, fours)
    ones, twos, threes, fours = add_rank(c3, ones, twos, threes, fours)
    ones, twos, threes, fours = add_rank(c4, ones, twos, threes, fours)
    ones, twos, threes, fours = add_rank(c5, ones, twos, threes, fours)
    ones, twos, threes, fours = add_rank(c6, ones, twos, threes, fours)
    ones, twos, threes, fours = add_rank(c7, ones, twos, threes, fours)
    local suits = SUIT_INCREMENT[c1] + SUIT_INCREMENT[c2] + SUIT_INCREMENT[c3] + SUIT_INCREMENT[c4]
        + SUIT_INCREMENT[c5] + SUIT_INCREMENT[c6] + SUIT_INCREMENT[c7]
    if not has_flush(suits) then
        return rank_value(ones, twos, threes, fours)
    end
    local suit = flush_suit(suits)
    return flush_value(bor(suited_bit(c1, suit), suited_bit(c2, suit), suited_bit(c3, suit),
        suited_bit(c4, suit), suited_bit(c5, suit), suited_bit(c6, suit), suited_bit(c7, suit)))
end

local function suited_ranks(hand, suit)
    local mask = 0
    for i = 1, #hand do
        mask = bor(mask, suited_bit(hand[i], suit))
    end
    return mask
end

function evaluator.evaluate(hand)
    local size = #hand
    if size < MIN_HAND or size > MAX_HAND then
        error("evaluate expects 5 to 7 cards, got " .. size, 2)
    end
    local ones, twos, threes, fours, suits = 0, 0, 0, 0, 0
    for i = 1, size do
        ones, twos, threes, fours = add_rank(hand[i], ones, twos, threes, fours)
        suits = suits + SUIT_INCREMENT[hand[i]]
    end
    if has_flush(suits) then
        return flush_value(suited_ranks(hand, flush_suit(suits)))
    end
    return rank_value(ones, twos, threes, fours)
end

function evaluator.category(value)
    return hand_value.name_of(hand_value.category_of(value))
end

-- Scores two hole cards against a full five card board.
function evaluator.evaluate_with_board(c1, c2, board)
    return evaluator.evaluate7(c1, c2, board[1], board[2], board[3], board[4], board[5])
end

return evaluator
