local bit = require("bit")
local cards = require("poker/core/cards")

local band, bor, lshift, rshift = bit.band, bit.bor, bit.lshift, bit.rshift

local hand_value = {}

hand_value.MIN_CARDS, hand_value.MAX_CARDS = 5, 7
hand_value.HIGH_CARD, hand_value.PAIR, hand_value.TWO_PAIR = 0, 1, 2
hand_value.TRIPS, hand_value.STRAIGHT, hand_value.FLUSH = 3, 4, 5
hand_value.FULL_HOUSE, hand_value.QUADS, hand_value.STRAIGHT_FLUSH = 6, 7, 8

local FIELD_SHIFT = cards.RANK_COUNT
local CATEGORY_SHIFT = 2 * cards.RANK_COUNT
local FIELD_MASK = lshift(1, cards.RANK_COUNT) - 1

local CATEGORY_NAMES = {
    [hand_value.HIGH_CARD] = "high_card", [hand_value.PAIR] = "pair", [hand_value.TWO_PAIR] = "two_pair",
    [hand_value.TRIPS] = "trips", [hand_value.STRAIGHT] = "straight", [hand_value.FLUSH] = "flush",
    [hand_value.FULL_HOUSE] = "full_house", [hand_value.QUADS] = "quads",
    [hand_value.STRAIGHT_FLUSH] = "straight_flush",
}

-- A value is category << 26 | primary ranks << 13 | kicker ranks, where each field is a 13-bit
-- rank mask. Comparing values as integers therefore compares hands lexicographically.
function hand_value.pack(category, primary, kickers)
    return bor(lshift(category, CATEGORY_SHIFT), lshift(primary, FIELD_SHIFT), kickers)
end

function hand_value.category_of(value)
    return rshift(value, CATEGORY_SHIFT)
end

function hand_value.primary_of(value)
    return band(rshift(value, FIELD_SHIFT), FIELD_MASK)
end

function hand_value.kickers_of(value)
    return band(value, FIELD_MASK)
end

function hand_value.name_of(category)
    return CATEGORY_NAMES[category]
end

return hand_value
