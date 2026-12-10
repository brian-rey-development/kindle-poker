local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")

local kit = {}

local HAND_SIZE = 5
local HOLE_SIZE = 2
local OPTION_IDS = { "a", "b", "c", "d", "e" }

kit.HAND_SIZE, kit.HOLE_SIZE = HAND_SIZE, HOLE_SIZE
-- Which of ten exercises are the special case, in an order a player cannot predict.
kit.MIXED = { false, true, true, false, false, true, false, true, false, true }
kit.CATEGORIES = {
    "high_card", "pair", "two_pair", "trips", "straight", "flush", "full_house", "quads", "straight_flush",
}
kit.STRENGTH = {}
for index, name in ipairs(kit.CATEGORIES) do kit.STRENGTH[name] = index end

function kit.pick(list, rng)
    return list[rng:next_int(#list)]
end

function kit.rotate(list, n)
    return list[(n - 1) % #list + 1]
end

function kit.deal(rng, ...)
    local deck, out, next_card = cards.shuffle(cards.deck(), rng), {}, 1
    for _, size in ipairs({ ... }) do
        local hand = {}
        for i = 1, size do
            hand[i] = deck[next_card]
            next_card = next_card + 1
        end
        out[#out + 1] = hand
    end
    return unpack(out)
end

function kit.join(first, second)
    local out = { unpack(first) }
    for _, card in ipairs(second) do out[#out + 1] = card end
    return out
end

function kit.category(hand)
    return evaluator.category(evaluator.evaluate(hand))
end

-- How many times the most repeated key appears, and how many keys appear exactly size times.
function kit.tally(hand, key_of)
    local counts, most = {}, 0
    for _, card in ipairs(hand) do
        local key = key_of(card)
        counts[key] = (counts[key] or 0) + 1
        most = math.max(most, counts[key])
    end
    return counts, most
end

function kit.groups_of(hand, size)
    local n = 0
    for _, count in pairs((kit.tally(hand, cards.rank))) do
        if count == size then n = n + 1 end
    end
    return n
end

function kit.longest_suit(hand)
    local _, most = kit.tally(hand, cards.suit)
    return most
end

function kit.hand(list)
    return { hand = cards.text(list) }
end

function kit.cards(list)
    return { cards = cards.text(list) }
end

function kit.text(key, params)
    return { key = key, params = params }
end

-- right and each wrong are options without an id. Ids follow the shuffled order.
function kit.options(rng, right, wrongs)
    local all = { right }
    for _, wrong in ipairs(wrongs) do all[#all + 1] = wrong end
    local shuffled, answer = cards.shuffle(all, rng), nil
    for index, option in ipairs(shuffled) do
        option.id = OPTION_IDS[index]
        if option == right then answer = option.id end
    end
    return shuffled, answer
end

function kit.choice(ask, options, answer, explain)
    return { kind = "choice", ask = ask, options = options, answer = answer, explain = explain }
end

local function side(hole, board)
    local all = kit.join(hole, board)
    local made = hand_description.describe(all)
    return { hole = hole, value = evaluator.evaluate(all), made = made, category = made.category }
end

function kit.matchup(rng)
    local board, a, b = kit.deal(rng, HAND_SIZE, HOLE_SIZE, HOLE_SIZE)
    return { board = board, a = side(a, board), b = side(b, board) }
end

function kit.matchup_scene(spot)
    return {
        hands = { { id = "a", cards = cards.text(spot.a.hole) }, { id = "b", cards = cards.text(spot.b.hole) } },
        board = cards.text(spot.board),
    }
end

-- True when both hands read the same out loud, such as two pairs of aces.
function kit.same_name(first, second)
    if first.key ~= second.key then return false end
    for name, value in pairs(first.params) do
        if second.params[name] ~= value then return false end
    end
    return true
end

-- Position in the sorted five cards where two hands of one category first differ, or nil on a tie.
function kit.deciding(first, second)
    for i = 1, HAND_SIZE do
        if cards.rank(first[i]) ~= cards.rank(second[i]) then return i end
    end
end

return kit
