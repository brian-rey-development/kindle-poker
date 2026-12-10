local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")
local kit = require("academy/kit")
local odds = require("academy/odds")

local family = { id = "outs" }

local FLOP, TURN = 3, 4
local COMMON = { 2, 4, 5, 6, 8, 9, 12, 15 }
local NEAR = { 1, -1, 2, -2, 3 }
local OPTION_COUNT = 4

-- The slips come first, then the numbers a player often hears.
local function count_options(rng, right, slips)
    local seen, wrongs = { [right] = true }, {}
    local function offer(value, mistake)
        if #wrongs < OPTION_COUNT - 1 and value > 1 and not seen[value] then
            seen[value] = true
            wrongs[#wrongs + 1] = { label = kit.text("ex.outs.option", { count = value }), mistake = mistake }
        end
    end
    for _, value in ipairs(slips) do offer(value, "reading") end
    for _, value in ipairs(cards.shuffle(COMMON, rng)) do
        if #wrongs < OPTION_COUNT - 2 then offer(value, "math") end
    end
    for _, step in ipairs(NEAR) do offer(right + step, "math") end
    return kit.options(rng, { label = kit.text("ex.outs.option", { count = right }) }, wrongs)
end

local function built(rng, scene, ask, count, slips, explain)
    local options, answer = count_options(rng, count, slips)
    return { scene = scene, steps = { kit.choice(kit.text(ask), options, answer, explain) } }
end

local SIMPLE = { "flush", "open", "gutshot", "open", "flush", "gutshot", "flush", "gutshot", "open", "flush" }
local ASKS = {
    flush = "ex.outs.flush.ask", open = "ex.outs.straight.ask", gutshot = "ex.outs.straight.ask",
    combo = "ex.outs.combo.ask",
}
local EXPLAINS = {
    flush = "ex.outs.flush.explain", open = "ex.outs.open.explain", gutshot = "ex.outs.gutshot.explain",
    combo = "ex.outs.combo.explain",
}
local SLIPS = { flush = { 13, 4 }, open = { 4, 9 }, gutshot = { 8, 9 }, combo = { 17, 9 } }

local function draw_exercise(rng, kind)
    local spot = odds.draw(rng, FLOP, kind)
    if not spot then return nil end
    local explain = kit.text(EXPLAINS[kind], { count = spot.outs })
    return built(rng, odds.scene(spot), ASKS[kind], spot.outs, SLIPS[kind], explain)
end

local function one_draw(rng, n)
    return draw_exercise(rng, kit.rotate(SIMPLE, n))
end

local function two_draws(rng)
    return draw_exercise(rng, "combo")
end

local function ranks_in(list)
    local counts = kit.tally(list, cards.rank)
    return counts
end

local function highest(list)
    local top = -1
    for _, card in ipairs(list) do top = math.max(top, cards.rank(card)) end
    return top
end

-- How many unseen cards have one of these ranks.
local function cards_left(spot, ranks)
    local count = 0
    for _, card in ipairs(odds.unseen(spot.hole, spot.board)) do
        if ranks[cards.rank(card)] then count = count + 1 end
    end
    return count
end

-- Each case says when a flop fits and which ranks improve the hand using the hero's own cards.
local CASES = {
    set = {
        category = "pair", slips = { 4, 6 },
        fits = function(first, second, board) return first == second and not board[first] end,
        ranks = function(first) return { [first] = true } end,
    },
    overcards = {
        category = "high_card", slips = { 3, 4 },
        fits = function(first, second, _, spot)
            return math.min(first, second) > highest(spot.board)
        end,
        ranks = function(first, second) return { [first] = true, [second] = true } end,
    },
    onePair = {
        category = "pair", slips = { 2, 3 },
        fits = function(first, second, board) return first ~= second and board[first] and not board[second] end,
        ranks = function(first, second) return { [first] = true, [second] = true } end,
    },
    twoPair = {
        category = "two_pair", slips = { 2, 8 },
        fits = function(first, second, board) return first ~= second and board[first] and board[second] end,
        ranks = function(first, second) return { [first] = true, [second] = true } end,
    },
}
local CASE_ORDER = {
    "set", "overcards", "onePair", "twoPair", "overcards", "onePair", "set", "twoPair", "onePair", "overcards",
}
local CASE_ASKS = {
    set = "ex.outs.set.ask", overcards = "ex.outs.overcards.ask", onePair = "ex.outs.onePair.ask",
    twoPair = "ex.outs.twoPair.ask",
}
local CASE_EXPLAINS = {
    set = "ex.outs.set.explain", overcards = "ex.outs.overcards.explain", onePair = "ex.outs.onePair.explain",
    twoPair = "ex.outs.twoPair.explain",
}

local function made_hand(rng, n)
    local name = kit.rotate(CASE_ORDER, n)
    local case = CASES[name]
    local hole, board = kit.deal(rng, kit.HOLE_SIZE, FLOP)
    local spot = { hole = hole, board = board }
    local on_board = ranks_in(board)
    local first, second = cards.rank(hole[1]), cards.rank(hole[2])
    local all = kit.join(hole, board)
    -- The pair check keeps the board unpaired, so every out belongs to the hero.
    if kit.groups_of(board, 1) ~= FLOP or kit.longest_suit(all) > 3 then return nil end
    if kit.category(all) ~= case.category or not case.fits(first, second, on_board, spot) then return nil end
    local count = cards_left(spot, case.ranks(first, second))
    local explain = kit.text(CASE_EXPLAINS[name], { count = count })
    return built(rng, odds.scene(spot), CASE_ASKS[name], count, case.slips, explain)
end

-- The river cards that put hand a ahead of hand b.
local function winners(a, b, board)
    local out = {}
    for _, card in ipairs(odds.unseen(a, b, board)) do
        local river = kit.join(board, { card })
        if evaluator.evaluate(kit.join(a, river)) > evaluator.evaluate(kit.join(b, river)) then
            out[#out + 1] = card
        end
    end
    return out
end

local function behind_on_turn(rng)
    local board, a, b = kit.deal(rng, TURN, kit.HOLE_SIZE, kit.HOLE_SIZE)
    local mine, theirs = kit.join(a, board), kit.join(b, board)
    if evaluator.evaluate(mine) >= evaluator.evaluate(theirs) then return nil end
    return { a = a, b = b, board = board, mine = mine, theirs = theirs }
end

local function rival_scene(spot)
    return {
        hands = { { id = "a", cards = cards.text(spot.a) }, { id = "b", cards = cards.text(spot.b) } },
        board = cards.text(spot.board),
    }
end

local MIN_WINNERS, MAX_WINNERS = 2, 15

local function beat_the_rival(rng)
    local spot = behind_on_turn(rng)
    if not spot or kit.category(spot.theirs) == "high_card" then return nil end
    local count = #winners(spot.a, spot.b, spot.board)
    if count < MIN_WINNERS or count > MAX_WINNERS then return nil end
    local explain = kit.text("ex.outs.rival.explain", {
        mine = kit.hand(hand_description.describe(spot.mine).best),
        theirs = kit.hand(hand_description.describe(spot.theirs).best), count = count,
    })
    return built(rng, rival_scene(spot), "ex.outs.rival.ask", count, {}, explain)
end

local function flush_cards(spot)
    local suit = cards.suit(spot.a[1])
    if cards.suit(spot.a[2]) ~= suit or kit.tally(spot.mine, cards.suit)[suit] ~= 4 then return nil end
    local out = {}
    for _, card in ipairs(odds.unseen(spot.a, spot.b, spot.board)) do
        if cards.suit(card) == suit then out[#out + 1] = card end
    end
    return out, suit
end

-- Some cards complete the flush and still lose, so counting suits gives too many outs.
local function spoiled_flush(rng)
    local spot = behind_on_turn(rng)
    if not spot then return nil end
    local draw, suit = flush_cards(spot)
    if not draw or kit.category(spot.mine) ~= "high_card" then return nil end
    local wins = winners(spot.a, spot.b, spot.board)
    for _, card in ipairs(wins) do
        if cards.suit(card) ~= suit then return nil end
    end
    local bad = #draw - #wins
    if bad == 0 or #wins < MIN_WINNERS then return nil end
    local explain = kit.text("ex.outs.spoiled.explain", { flush = #draw, bad = bad, count = #wins })
    return built(rng, rival_scene(spot), "ex.outs.spoiled.ask", #wins, { #draw, 9 }, explain)
end

local LEVELS = { one_draw, made_hand, two_draws, beat_the_rival, spoiled_flush }

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
