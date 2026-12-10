local util = require("poker/core/util")

local cards = {}

local RANKS = "23456789TJQKA"
local SUITS = "cdhs"
local SUIT_COUNT = 4
local DECK_SIZE = #RANKS * SUIT_COUNT

cards.DECK_SIZE = DECK_SIZE
cards.HAND_SIZE = 2
cards.BOARD_SIZE = 5
cards.RANK_COUNT = #RANKS
cards.ACE_RANK = cards.RANK_COUNT - 1
cards.FIVE_RANK = RANKS:find("5", 1, true) - 1
cards.SUIT_COUNT = SUIT_COUNT

function cards.rank(card)
    return math.floor(card / SUIT_COUNT)
end

function cards.suit(card)
    return card % SUIT_COUNT
end

function cards.make(rank, suit)
    return rank * SUIT_COUNT + suit
end

function cards.parse(text)
    if type(text) ~= "string" or #text ~= 2 then
        return util.fail("invalid_card", text)
    end
    local rank = RANKS:find(text:sub(1, 1):upper(), 1, true)
    local suit = SUITS:find(text:sub(2, 2):lower(), 1, true)
    if not rank or not suit then
        return util.fail("invalid_card", text)
    end
    return cards.make(rank - 1, suit - 1)
end

function cards.format(card)
    local rank, suit = cards.rank(card) + 1, cards.suit(card) + 1
    return RANKS:sub(rank, rank) .. SUITS:sub(suit, suit)
end

function cards.text(list)
    local parts = {}
    for i, card in ipairs(list) do
        parts[i] = cards.format(card)
    end
    return table.concat(parts, " ")
end

function cards.parse_list(text)
    local out = {}
    for token in text:gmatch("%S+") do
        local card, err = cards.parse(token)
        if not card then
            return nil, err
        end
        out[#out + 1] = card
    end
    return out
end

function cards.deck()
    local deck = {}
    for card = 0, DECK_SIZE - 1 do
        deck[#deck + 1] = card
    end
    return deck
end

function cards.shuffle(deck, rng)
    local out = {}
    for i = 1, #deck do
        out[i] = deck[i]
    end
    for i = #out, 2, -1 do
        local j = rng:next_int(i)
        out[i], out[j] = out[j], out[i]
    end
    return out
end

return cards
