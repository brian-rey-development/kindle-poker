local bit = require("bit")
local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_value = require("poker/core/hand_value")
local rank_tables = require("poker/core/rank_tables")

local bxor, lshift = bit.bxor, bit.lshift

local hand_description = {}

local MIN_HAND = hand_value.MIN_CARDS
local HIGH_CARD, TWO_PAIR, STRAIGHT = hand_value.HIGH_CARD, hand_value.TWO_PAIR, hand_value.STRAIGHT
local FLUSH, FULL_HOUSE, STRAIGHT_FLUSH = hand_value.FLUSH, hand_value.FULL_HOUSE, hand_value.STRAIGHT_FLUSH
local TOP1 = rank_tables.TOP1

local RANK_OF_BIT, RANK_SYMBOL = {}, {}

local function build_rank_tables()
    for rank = 0, cards.RANK_COUNT - 1 do
        RANK_OF_BIT[lshift(1, rank)] = rank
        RANK_SYMBOL[rank] = cards.format(cards.make(rank, 0)):sub(1, 1)
    end
end

build_rank_tables()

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
    return { [hand_value.name_of(category)] = symbol_of(primary) }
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

function hand_description.describe(hand)
    local value = evaluator.evaluate(hand)
    local category, primary = hand_value.category_of(value), hand_value.primary_of(value)
    local params = describe_params(category, primary, hand_value.kickers_of(value))
    local is_straight = category == STRAIGHT or category == STRAIGHT_FLUSH
    local best = arrange(find_five(hand, value, 1, {}), is_straight and primary == lshift(1, cards.FIVE_RANK))
    local is_royal = category == STRAIGHT_FLUSH and primary == lshift(1, cards.ACE_RANK)
    return {
        category = hand_value.name_of(category),
        best = best,
        key = "hand." .. (is_royal and "royal_flush" or hand_value.name_of(category)),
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
function hand_description.render(description, translate)
    local params = {}
    for name, symbol in pairs(description.params) do
        for _, form in ipairs(FORMS) do
            params[name .. form.suffix] = translate(form.prefix .. symbol)
        end
    end
    return translate(description.key, params)
end

return hand_description
