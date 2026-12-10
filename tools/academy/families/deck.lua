-- Reading single cards, for someone who has never held a deck.
local cards = require("poker/core/cards")
local kit = require("academy/kit")

local family = { id = "deck", counts = { 10, 10, 10, 10, 10 } }

local ACE, JACK = cards.RANK_COUNT - 1, 9
local CLOSE = 3
local BOARD, SEVEN = 5, 7
local SAME_SUIT = 3
local SUIT_ASKS = {
    "ex.deck.suit.clubs", "ex.deck.suit.diamonds", "ex.deck.suit.hearts", "ex.deck.suit.spades",
}

local function card_label(card)
    return kit.text("ex.kickers.card", { card = kit.cards({ card }) })
end

local function higher_of_two(rng)
    local hole = kit.deal(rng, kit.HOLE_SIZE)
    local first, second = cards.rank(hole[1]), cards.rank(hole[2])
    local gap = math.abs(first - second)
    if gap == 0 or gap > CLOSE or math.max(first, second) < JACK then return nil end
    local high, low = hole[1], hole[2]
    if second > first then high, low = low, high end
    local options, answer = kit.options(rng, { label = card_label(high) },
        { { label = card_label(low), mistake = "concept" } })
    local explain = kit.text("ex.deck.higher.explain", { high = kit.cards({ high }), low = kit.cards({ low }) })
    local step = kit.choice(kit.text("ex.deck.higher.ask"), options, answer, explain)
    return { scene = { hero = cards.text(hole) }, steps = { step } }
end

local function highest_on_board(rng)
    local board = kit.deal(rng, BOARD)
    if kit.groups_of(board, 1) ~= BOARD then return nil end
    local sorted = { unpack(board) }
    table.sort(sorted, function(a, b) return cards.rank(a) > cards.rank(b) end)
    if cards.rank(sorted[1]) < JACK then return nil end
    local wrongs = {}
    for i = 2, 4 do wrongs[#wrongs + 1] = { label = card_label(sorted[i]), mistake = "concept" } end
    local options, answer = kit.options(rng, { label = card_label(sorted[1]) }, wrongs)
    local explain = kit.text("ex.deck.highest.explain", { high = kit.cards({ sorted[1] }) })
    local step = kit.choice(kit.text("ex.deck.highest.ask"), options, answer, explain)
    return { scene = { board = cards.text(board) }, steps = { step } }
end

local function seven_cards(rng)
    local hole, board = kit.deal(rng, kit.HOLE_SIZE, BOARD)
    return { hero = cards.text(hole), board = cards.text(board) }, kit.join(hole, board)
end

local function tap(scene, chosen, ask, explain_key)
    local step = {
        kind = "cards", pick = #chosen, ask = kit.text(ask), accept = { cards.text(chosen) },
        explain = kit.text(explain_key, { cards = kit.cards(chosen) }),
    }
    return { scene = scene, steps = { step } }
end

local function filter(list, keep)
    local out = {}
    for _, card in ipairs(list) do
        if keep(card) then out[#out + 1] = card end
    end
    return out
end

local function same_suit(rng, n)
    local suit = (n - 1) % cards.SUIT_COUNT
    local scene, all = seven_cards(rng)
    local chosen = filter(all, function(card) return cards.suit(card) == suit end)
    if #chosen ~= SAME_SUIT then return nil end
    return tap(scene, chosen, SUIT_ASKS[suit + 1], "ex.deck.suit.explain")
end

local function same_value(rng)
    local scene, all = seven_cards(rng)
    if kit.groups_of(all, 2) ~= 1 or kit.groups_of(all, 1) ~= SEVEN - 2 then return nil end
    local counts = kit.tally(all, cards.rank)
    local chosen = filter(all, function(card) return counts[cards.rank(card)] == 2 end)
    return tap(scene, chosen, "ex.deck.value.ask", "ex.deck.value.explain")
end

-- The five cards whose values end in high, or nil. The ace also counts below the two.
local function run_ending(all, high)
    local out = {}
    for rank = high - BOARD + 1, high do
        local wanted = rank < 0 and ACE or rank
        local found = filter(all, function(card) return cards.rank(card) == wanted end)[1]
        if not found then return nil end
        out[#out + 1] = found
    end
    return out
end

local function in_a_row(rng)
    local scene, all = seven_cards(rng)
    if kit.groups_of(all, 1) ~= SEVEN then return nil end
    local runs = {}
    for high = BOARD - 2, ACE do runs[#runs + 1] = run_ending(all, high) end
    if #runs ~= 1 then return nil end
    return tap(scene, runs[1], "ex.deck.run.ask", "ex.deck.run.explain")
end

local LEVELS = { higher_of_two, highest_on_board, same_suit, same_value, in_a_row }

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
