local cards = require("poker/core/cards")
local util = require("poker/core/util")

local combos = {}

local RANK_COUNT = 13
local CARD_COUNT = 52
local RANK_KEY_STRIDE = 2048

combos.COUNT = CARD_COUNT * (CARD_COUNT - 1) / 2
combos.CLASS_COUNT = RANK_COUNT * RANK_COUNT

local first_card, second_card = {}, {}

local function build_combo_tables()
    for high = 1, CARD_COUNT - 1 do
        for low = 0, high - 1 do
            local index = high * (high - 1) / 2 + low + 1
            first_card[index], second_card[index] = low, high
        end
    end
end

function combos.index(c1, c2)
    if c1 > c2 then
        c1, c2 = c2, c1
    end
    return c2 * (c2 - 1) / 2 + c1 + 1
end

function combos.cards(index)
    return first_card[index], second_card[index]
end

local function rank_symbol(rank)
    return cards.format(cards.make(rank, 0)):sub(1, 1)
end

local classes = {}
local class_by_shape = {}
local class_by_name = {}
local class_combos = {}

local function shape_key(high, low, suited)
    return (high * RANK_COUNT + low) * 2 + (suited and 1 or 0)
end

local function class_label(high, low, suited)
    if high == low then
        return rank_symbol(high) .. rank_symbol(low)
    end
    return rank_symbol(high) .. rank_symbol(low) .. (suited and "s" or "o")
end

local function add_class(high, low, suited)
    local index = #classes + 1
    classes[index] = { high = high, low = low, suited = suited, name = class_label(high, low, suited) }
    class_by_shape[shape_key(high, low, suited)] = index
    class_by_name[classes[index].name] = index
    class_combos[index] = {}
end

local function build_classes()
    for rank = RANK_COUNT - 1, 0, -1 do
        add_class(rank, rank, false)
    end
    for _, suited in ipairs({ true, false }) do
        for high = RANK_COUNT - 1, 1, -1 do
            for low = high - 1, 0, -1 do
                add_class(high, low, suited)
            end
        end
    end
end

function combos.class_of(c1, c2)
    local r1, r2 = cards.rank(c1), cards.rank(c2)
    local suited = cards.suit(c1) == cards.suit(c2)
    return class_by_shape[shape_key(math.max(r1, r2), math.min(r1, r2), suited)]
end

local function assign_combos_to_classes()
    for index = 1, combos.COUNT do
        local class = combos.class_of(first_card[index], second_card[index])
        local list = class_combos[class]
        list[#list + 1] = index
    end
end

function combos.class_name(class)
    return classes[class].name
end

function combos.class_combos(class)
    return class_combos[class]
end

local function normalize(name)
    return name:sub(1, 2):upper() .. name:sub(3):lower()
end

local function resolve_class(spec)
    if type(spec) == "number" then
        return classes[spec] and spec
    end
    return type(spec) == "string" and class_by_name[normalize(spec)] or nil
end

function combos.parse_class(name)
    local class = resolve_class(name)
    if not class then
        return util.fail("invalid_class", name)
    end
    return class
end

function combos.range(specs, weight)
    local range = {}
    for _, spec in ipairs(specs) do
        local class, err = combos.parse_class(spec)
        if not class then
            return nil, err
        end
        for _, index in ipairs(class_combos[class]) do
            range[index] = weight or 1
        end
    end
    return range
end

local function ranked_keys(scores)
    local keys = {}
    for index = 1, combos.COUNT do
        local score = scores[index]
        if score then
            keys[#keys + 1] = score * RANK_KEY_STRIDE + index
        end
    end
    table.sort(keys)
    return keys
end

local function score_of(key)
    return math.floor(key / RANK_KEY_STRIDE)
end

-- Ranks the combos that have a score, weakest first, with equal scores ordered by combo index. Combos
-- of equal score share one mid-rank, the average of the 1-based positions they hold. Returns the combos
-- in order, the mid-rank of each combo and how many were ranked.
function combos.rank(scores)
    local keys = ranked_keys(scores)
    local total, order, mid, first = #keys, {}, {}, 1
    for position, key in ipairs(keys) do
        order[position] = key % RANK_KEY_STRIDE
        if position == total or score_of(keys[position + 1]) ~= score_of(key) then
            for tied = first, position do
                mid[order[tied]] = (first + position) / 2
            end
            first = position + 1
        end
    end
    return order, mid, total
end

build_combo_tables()
build_classes()
assign_combos_to_classes()

return combos
