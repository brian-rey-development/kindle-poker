local bit = require("bit")
local cards = require("poker/core/cards")
local hand_value = require("poker/core/hand_value")

local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift

local rank_tables = {}

local MASK_COUNT = lshift(1, cards.RANK_COUNT)
local STRAIGHT_LENGTH = hand_value.MIN_CARDS
local WHEEL_MASK = 0x100F

rank_tables.SUIT_BITS = 4

-- RANK_BIT and SUIT_INCREMENT are indexed by card. TOPn and STRAIGHT_HIGH are indexed by a rank mask:
-- TOPn keeps its n highest ranks and STRAIGHT_HIGH holds the top rank of the best straight, or 0.
local RANK_BIT, SUIT_INCREMENT = {}, {}
local TOP1, TOP2, TOP3, TOP5, STRAIGHT_HIGH = {}, {}, {}, {}, {}

local function build_card_tables()
    for card = 0, cards.DECK_SIZE - 1 do
        RANK_BIT[card] = lshift(1, cards.rank(card))
        SUIT_INCREMENT[card] = lshift(1, rank_tables.SUIT_BITS * cards.suit(card))
    end
end

local function build_top_tables()
    local top = { [0] = { [0] = 0 } }
    for count = 1, hand_value.MIN_CARDS do
        top[count] = { [0] = 0 }
    end
    for mask = 1, MASK_COUNT - 1 do
        local highest = mask > 1 and lshift(top[1][rshift(mask, 1)], 1) or 1
        local rest = bxor(mask, highest)
        top[1][mask] = highest
        for count = 2, hand_value.MIN_CARDS do
            top[count][mask] = bor(highest, top[count - 1][rest])
        end
    end
    TOP1, TOP2, TOP3, TOP5 = top[1], top[2], top[3], top[hand_value.MIN_CARDS]
    rank_tables.TOP1, rank_tables.TOP2, rank_tables.TOP3, rank_tables.TOP5 = TOP1, TOP2, TOP3, TOP5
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
        local wheel = band(mask, WHEEL_MASK) == WHEEL_MASK and lshift(1, cards.FIVE_RANK) or 0
        STRAIGHT_HIGH[mask] = run ~= 0 and lshift(TOP1[run], STRAIGHT_LENGTH - 1) or wheel
    end
end

build_card_tables()
build_top_tables()
build_straight_table()
rank_tables.RANK_BIT, rank_tables.SUIT_INCREMENT, rank_tables.STRAIGHT_HIGH = RANK_BIT, SUIT_INCREMENT, STRAIGHT_HIGH

return rank_tables
