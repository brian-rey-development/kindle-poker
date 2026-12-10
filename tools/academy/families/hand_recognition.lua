local bit = require("bit")
local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")
local kit = require("academy/kit")

local family = { id = "hand_recognition" }

local OPTION_COUNT = 4
local FLOP, RIVER = 3, 5
family.counts = { 20, 30, 30, 20, 20 }

local ALMOST = 4
local STRAIGHT_SIZE = 5
local ACE, LOWEST_STRAIGHT_HIGH = 12, 3
local LABELS = {
    high_card = "ex.category.high_card", pair = "ex.category.pair", two_pair = "ex.category.two_pair",
    trips = "ex.category.trips", straight = "ex.category.straight", flush = "ex.category.flush",
    full_house = "ex.category.full_house", quads = "ex.category.quads",
    straight_flush = "ex.category.straight_flush",
}

local function rank_mask(hand)
    local mask = 0
    for _, card in ipairs(hand) do mask = bit.bor(mask, bit.lshift(1, cards.rank(card))) end
    return mask
end

local function one_rank_from_straight(hand)
    local mask = rank_mask(hand)
    if evaluator.has_straight(mask) then return false end
    for rank = 0, cards.RANK_COUNT - 1 do
        if evaluator.has_straight(bit.bor(mask, bit.lshift(1, rank))) then return true end
    end
    return false
end

-- The ranks of the straight that ends in high. In the lowest one the ace counts as one.
local function straight_ranks(high)
    local out = {}
    for rank = high - STRAIGHT_SIZE + 1, high do out[#out + 1] = rank < 0 and ACE or rank end
    return out
end

local function card_of_rank(hand, rank)
    for _, card in ipairs(hand) do
        if cards.rank(card) == rank then return card end
    end
end

-- The cards of the highest straight that the hand holds exactly size ranks of.
local function straight_cards(hand, size)
    for high = ACE, LOWEST_STRAIGHT_HIGH, -1 do
        local found = {}
        for _, rank in ipairs(straight_ranks(high)) do found[#found + 1] = card_of_rank(hand, rank) end
        if #found == size then return found end
    end
end

local function below_straight(category)
    return kit.STRENGTH[category] < kit.STRENGTH.straight
end

-- A trap is a hand that tempts a reader into one wrong category, and says why it is wrong.
local TRAPS = {
    four_flush = {
        fits = function(hand, category) return below_straight(category) and kit.longest_suit(hand) == ALMOST end,
        lure = "flush", why = "ex.hand_recognition.why.fourFlush",
    },
    four_straight = {
        fits = function(hand, category) return below_straight(category) and one_rank_from_straight(hand) end,
        lure = "straight", why = "ex.hand_recognition.why.fourStraight",
        params = function(hand) return { four = kit.cards(straight_cards(hand, ALMOST)) } end,
    },
    split_straight_flush = {
        fits = function(hand, category) return category == "flush" and evaluator.has_straight(rank_mask(hand)) end,
        lure = "straight_flush", why = "ex.hand_recognition.why.splitStraightFlush",
        params = function(hand)
            local straight = kit.cards(straight_cards(hand, STRAIGHT_SIZE))
            return { straight = straight, flush = kit.cards(hand_description.describe(hand).best) }
        end,
    },
    three_pairs = {
        fits = function(hand, category) return category == "two_pair" and kit.groups_of(hand, 2) == 3 end,
        lure = "full_house", why = "ex.hand_recognition.why.threePairs",
    },
    two_trips = {
        fits = function(hand, category) return category == "full_house" and kit.groups_of(hand, 3) == 2 end,
        lure = "trips", why = "ex.hand_recognition.why.twoTrips",
    },
}

local LEVELS = {
    { board = FLOP, targets = { "high_card", "pair", "two_pair", "trips", "pair" } },
    { board = FLOP, targets = { "straight", "flush", "full_house", "quads", "straight_flush" } },
    { board = RIVER, targets = { "pair", "two_pair", "trips", "straight", "flush" } },
    { board = RIVER, traps = { "four_flush", "four_straight" } },
    { board = RIVER, traps = { "split_straight_flush", "three_pairs", "two_trips" } },
}

local function neighbors(category, skip)
    local out = {}
    for _, name in ipairs(kit.CATEGORIES) do
        if name ~= category and name ~= skip then out[#out + 1] = name end
    end
    local at = kit.STRENGTH[category]
    table.sort(out, function(a, b)
        local da, db = math.abs(kit.STRENGTH[a] - at), math.abs(kit.STRENGTH[b] - at)
        if da ~= db then return da < db end
        return kit.STRENGTH[a] < kit.STRENGTH[b]
    end)
    return out
end

local function lure_option(trap, hand)
    local why = kit.text(trap.why, trap.params and trap.params(hand))
    return { label = kit.text(LABELS[trap.lure]), mistake = "reading", why = why }
end

local function wrong_options(category, trap, hand)
    local wrongs = {}
    if trap then wrongs[1] = lure_option(trap, hand) end
    for _, name in ipairs(neighbors(category, trap and trap.lure)) do
        if #wrongs == OPTION_COUNT - 1 then break end
        wrongs[#wrongs + 1] = { label = kit.text(LABELS[name]), mistake = "concept" }
    end
    return wrongs
end

local function exercise(rng, hole, board, trap)
    local made = hand_description.describe(kit.join(hole, board))
    local right = { label = kit.text(LABELS[made.category]) }
    local wrongs = wrong_options(made.category, trap, kit.join(hole, board))
    local options, answer = kit.options(rng, right, wrongs)
    local explain = kit.text("ex.hand_recognition.explain", { made = kit.hand(made.best), five = kit.cards(made.best) })
    local step = kit.choice(kit.text("ex.hand_recognition.ask"), options, answer, explain)
    step.mark = cards.text(made.best)
    return { scene = { hero = cards.text(hole), board = cards.text(board) }, steps = { step } }
end

local function fits(rules, hand, category, trap, n)
    if trap then return trap.fits(hand, category) end
    return category == kit.rotate(rules.targets, n)
end

function family.build(level, rng, n)
    local rules = LEVELS[level]
    local hole, board = kit.deal(rng, kit.HOLE_SIZE, rules.board)
    local hand = kit.join(hole, board)
    local category = kit.category(hand)
    local trap = rules.traps and TRAPS[kit.rotate(rules.traps, n)]
    if not fits(rules, hand, category, trap, n) then return nil end
    -- A royal flush has its own name, which would make the straight flush label read as wrong.
    if category == "straight_flush" and hand_description.describe(hand).key == "hand.royal_flush" then return nil end
    return exercise(rng, hole, board, trap)
end

return family
