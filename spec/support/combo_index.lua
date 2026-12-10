local combos = require("poker/core/combos")

local combo_index = {}

local CARD_COUNT = 52
local slots = {}

for index = 1, combos.COUNT do
    local low, high = combos.cards(index)
    slots[low * CARD_COUNT + high] = index
end

-- The slot of a pair of cards in a range, whatever the order of the two cards.
function combo_index.of(c1, c2)
    return slots[math.min(c1, c2) * CARD_COUNT + math.max(c1, c2)]
end

return combo_index
