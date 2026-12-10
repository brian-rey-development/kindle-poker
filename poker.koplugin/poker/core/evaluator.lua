local bit = require("bit")
local cards = require("poker/core/cards")

local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift

local evaluator = {}

local RANK_COUNT, SUIT_COUNT, DECK_SIZE = cards.RANK_COUNT, cards.SUIT_COUNT, cards.DECK_SIZE
local MASK_COUNT = lshift(1, RANK_COUNT)
local MIN_HAND, MAX_HAND = 5, 7
local ACE, FIVE = 12, 3
local STRAIGHT_LENGTH = 5
local WHEEL_MASK = 0x100F

local FIELD_SHIFT = RANK_COUNT
local CATEGORY_SHIFT = 2 * RANK_COUNT
local FIELD_MASK = MASK_COUNT - 1

local SUIT_BITS = 4
local FLUSH_PROBE = 0x3333
local FLUSH_FLAGS = 0x8888
local NIBBLE_MASK = 0xF

local HIGH_CARD, PAIR, TWO_PAIR, TRIPS, STRAIGHT = 0, 1, 2, 3, 4
local FLUSH, FULL_HOUSE, QUADS, STRAIGHT_FLUSH = 5, 6, 7, 8
local CATEGORY_NAMES = {
    [HIGH_CARD] = "high_card", [PAIR] = "pair", [TWO_PAIR] = "two_pair", [TRIPS] = "trips",
    [STRAIGHT] = "straight", [FLUSH] = "flush", [FULL_HOUSE] = "full_house", [QUADS] = "quads",
    [STRAIGHT_FLUSH] = "straight_flush",
}

-- A value is category << 26 | primary ranks << 13 | kicker ranks, where each field is a 13-bit
-- rank mask. Comparing values as integers therefore compares hands lexicographically.

local RANK_BIT, SUIT_INCREMENT = {}, {}
local TOP1, TOP2, TOP3, TOP5, STRAIGHT_HIGH = {}, {}, {}, {}, {}

local function build_card_tables()
    for card = 0, DECK_SIZE - 1 do
        RANK_BIT[card] = lshift(1, cards.rank(card))
        SUIT_INCREMENT[card] = lshift(1, SUIT_BITS * cards.suit(card))
    end
end

local function build_top_tables()
    local top = { [0] = { [0] = 0 } }
    for count = 1, MIN_HAND do
        top[count] = { [0] = 0 }
    end
    for mask = 1, MASK_COUNT - 1 do
        local highest = mask > 1 and lshift(top[1][rshift(mask, 1)], 1) or 1
        local rest = bxor(mask, highest)
        top[1][mask] = highest
        for count = 2, MIN_HAND do
            top[count][mask] = bor(highest, top[count - 1][rest])
        end
    end
    TOP1, TOP2, TOP3, TOP5 = top[1], top[2], top[3], top[MIN_HAND]
end

local function run_of_five(mask)
    local run = mask
    for shift = 1, STRAIGHT_LENGTH - 1 do
        run = band(run, rshift(mask, shift))
    end
    return run
end

local function build_straight_table()
    STRAIGHT_HIGH[0] = 0
    for mask = 1, MASK_COUNT - 1 do
        local run = run_of_five(mask)
        local wheel = band(mask, WHEEL_MASK) == WHEEL_MASK and lshift(1, FIVE) or 0
        STRAIGHT_HIGH[mask] = run ~= 0 and lshift(TOP1[run], STRAIGHT_LENGTH - 1) or wheel
    end
end

function evaluator.has_straight(rank_mask)
    return STRAIGHT_HIGH[rank_mask] ~= 0
end

local function pack(category, primary, kickers)
    return bor(lshift(category, CATEGORY_SHIFT), lshift(primary, FIELD_SHIFT), kickers)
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
    return CATEGORY_NAMES[rshift(value, CATEGORY_SHIFT)]
end

local RANK_OF_BIT, RANK_SYMBOL = {}, {}

local function build_rank_tables()
    for rank = 0, RANK_COUNT - 1 do
        RANK_OF_BIT[lshift(1, rank)] = rank
        RANK_SYMBOL[rank] = cards.format(cards.make(rank, 0)):sub(1, 1)
    end
end

local function symbol_of(rank_bit)
    return RANK_SYMBOL[RANK_OF_BIT[rank_bit]]
end

local function describe_params(category, primary, kickers)
    local top_primary = TOP1[primary]
    if category == HIGH_CARD or category == FLUSH then
        return { high = symbol_of(TOP1[kickers]) }
    elseif category == STRAIGHT or category == STRAIGHT_FLUSH then
        return { high = symbol_of(primary) }
    elseif category == TWO_PAIR then
        return { high = symbol_of(top_primary), low = symbol_of(bxor(primary, top_primary)) }
    elseif category == FULL_HOUSE then
        return { trips = symbol_of(primary), pair = symbol_of(kickers) }
    end
    return { [CATEGORY_NAMES[category]] = symbol_of(primary) }
end

local function copy_prefix(list, size)
    local out = {}
    for i = 1, size do
        out[i] = list[i]
    end
    return out
end

local function find_five(hand, value, start, pick)
    if #pick == MIN_HAND then
        return evaluator.evaluate(pick) == value and copy_prefix(pick, MIN_HAND) or nil
    end
    for i = start, #hand - (MIN_HAND - 1 - #pick) do
        pick[#pick + 1] = hand[i]
        local found = find_five(hand, value, i + 1, pick)
        pick[#pick] = nil
        if found then
            return found
        end
    end
end

local function sort_by_count(best)
    local counts = {}
    for _, card in ipairs(best) do
        local rank = cards.rank(card)
        counts[rank] = (counts[rank] or 0) + 1
    end
    table.sort(best, function(a, b)
        local ra, rb = cards.rank(a), cards.rank(b)
        if counts[ra] ~= counts[rb] then
            return counts[ra] > counts[rb]
        end
        if ra ~= rb then
            return ra > rb
        end
        return a > b
    end)
end

local function arrange(best, is_wheel)
    sort_by_count(best)
    if is_wheel then
        table.insert(best, table.remove(best, 1))
    end
    return best
end

function evaluator.describe(hand)
    local value = evaluator.evaluate(hand)
    local category = rshift(value, CATEGORY_SHIFT)
    local primary = band(rshift(value, FIELD_SHIFT), FIELD_MASK)
    local params = describe_params(category, primary, band(value, FIELD_MASK))
    local is_straight = category == STRAIGHT or category == STRAIGHT_FLUSH
    local best = arrange(find_five(hand, value, 1, {}), is_straight and primary == lshift(1, FIVE))
    local is_royal = category == STRAIGHT_FLUSH and primary == lshift(1, ACE)
    return {
        category = CATEGORY_NAMES[category],
        best = best,
        key = "hand." .. (is_royal and "royal_flush" or CATEGORY_NAMES[category]),
        params = params,
    }
end

local FORMS = {
    { suffix = "", prefix = "hand.rank." },
    { suffix = "Pl", prefix = "hand.rank_pl." },
    { suffix = "The", prefix = "hand.rank_the." },
}

-- Each rank param is offered in three grammatical forms ({high}, {highPl}, {highThe}) so that
-- every language picks the plural or the article its own sentence needs.
function evaluator.render(description, translate)
    local params = {}
    for name, symbol in pairs(description.params) do
        for _, form in ipairs(FORMS) do
            params[name .. form.suffix] = translate(form.prefix .. symbol)
        end
    end
    return translate(description.key, params)
end

build_card_tables()
build_top_tables()
build_straight_table()
build_rank_tables()

-- Scores two hole cards against a full five card board.
function evaluator.evaluate_with_board(c1, c2, board)
    return evaluator.evaluate7(c1, c2, board[1], board[2], board[3], board[4], board[5])
end

return evaluator
