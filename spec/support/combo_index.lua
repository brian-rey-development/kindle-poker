local cards = require("poker/core/cards")
local combos = require("poker/core/combos")

local combo_index = {}

local slots = {}

for index = 1, combos.COUNT do
    local low, high = combos.cards(index)
    slots[low * cards.DECK_SIZE + high] = index
end

-- The slot of a pair of cards in a range, whatever the order of the two cards.
function combo_index.of(c1, c2)
    return slots[math.min(c1, c2) * cards.DECK_SIZE + math.max(c1, c2)]
end

-- The class a name such as "AKs" stands for.
function combo_index.class(name)
    for class = 1, combos.CLASS_COUNT do
        if combos.class_name(class) == name then
            return class
        end
    end
    error("unknown class " .. name)
end

-- The cards of a text such as "As Kd".
function combo_index.hand(text)
    return assert(cards.parse_list(text))
end

-- A range that holds one combo, given as two cards or as the text of both.
function combo_index.single(first, second)
    if second == nil then
        first, second = unpack(combo_index.hand(first))
    end
    return { [combo_index.of(first, second)] = 1 }
end

return combo_index
