-- Three hands played from the first card to the end. Level 1 is before the flop and level 5 the showdown,
-- and the n-th exercise of every level belongs to the n-th hand.
local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local kit = require("academy/kit")
local table_spot = require("academy/table_spot")

local family = { id = "first_hand", counts = { 3, 3, 3, 3, 3 } }

local HANDS = {
    { id = "a", hero = "As Kd", flop = "Ah 7c 2d", turn = "9s", river = "4c", rival = "Ac Qh", made = "pair" },
    { id = "b", hero = "Qs Qh", flop = "8d 5c 2h", turn = "3s", river = "5h", rival = "8s 9s", made = "two_pair" },
    { id = "c", hero = "Ks Js", flop = "Kh 9c 4d", turn = "6s", river = "2h", rival = "Kc Ad", made = "pair" },
}
local FLOP_POT, TURN_POT, TURN_BET = 65, 145, 50
local RECOGNIZE = { "high_card", "pair", "two_pair", "trips" }

local function board_of(hand, upto)
    local parts = { hand.flop, upto >= 4 and hand.turn or nil, upto >= 5 and hand.river or nil }
    return table.concat(parts, " ")
end

local function built(scene, ask, options, answer, explain)
    return { scene = scene, steps = { kit.choice(kit.text(ask), options, answer, explain) } }
end

local function option(key, mistake, params)
    return { label = kit.text(key, params), mistake = mistake }
end

local function preflop(rng, hand)
    local spot = table_spot.new(rng, "btn")
    spot.blinds, spot.stack = { 5, 10 }, 1000
    table_spot.until_hero(spot, false, {})
    local options, answer = kit.options(rng, option("ex.action.raise"), { option("ex.action.fold", "applying") })
    local explain = kit.text("ex.first_hand.preflop.explain." .. hand.id)
    return built({ hero = hand.hero, table = spot }, "ex.first_hand.preflop.ask", options, answer, explain)
end

local function flop(rng, hand)
    local options, answer = kit.options(rng, option("ex.action.bet"), { option("ex.action.fold", "concept") })
    local explain = kit.text("ex.first_hand.flop.explain." .. hand.id)
    local scene = { hero = hand.hero, board = hand.flop, pot = FLOP_POT }
    return built(scene, "ex.first_hand.flop.ask", options, answer, explain)
end

local function chips(value, mistake)
    return option("ex.rules.chips", mistake, { amount = { chips = value } })
end

-- Each hand meets a different thing that can happen on the turn.
local TURNS = {
    a = function()
        return option("ex.first_hand.turn.river"), {
            option("ex.first_hand.turn.lose", "concept"), option("ex.first_hand.turn.win", "concept"),
        }
    end,
    b = function()
        return option("ex.first_hand.turn.win"), {
            option("ex.first_hand.turn.river", "concept"), option("ex.first_hand.turn.show", "concept"),
        }
    end,
    c = function()
        return chips(TURN_BET), { chips(TURN_POT, "reading"), chips(TURN_POT + TURN_BET, "concept") }
    end,
}

local function turn(rng, hand)
    local scene = { hero = hand.hero, board = board_of(hand, 4), pot = TURN_POT }
    if hand.id == "c" then scene.bet = TURN_BET end
    local options, answer = kit.options(rng, TURNS[hand.id]())
    local explain = kit.text("ex.first_hand.turn.explain." .. hand.id)
    return built(scene, "ex.first_hand.turn.ask." .. hand.id, options, answer, explain)
end

local function river(rng, hand)
    local scene = { hero = hand.hero, board = board_of(hand, 5) }
    local seven = kit.join(cards.parse_list(scene.hero), cards.parse_list(scene.board))
    assert(kit.category(seven) == hand.made, "hand " .. hand.id .. " does not make " .. hand.made)
    local wrongs = {}
    for _, name in ipairs(RECOGNIZE) do
        if name ~= hand.made then wrongs[#wrongs + 1] = option("ex.category." .. name, "reading") end
    end
    local options, answer = kit.options(rng, option("ex.category." .. hand.made), wrongs)
    local explain = kit.text("ex.first_hand.river.explain." .. hand.id)
    return built(scene, "ex.first_hand.river.ask", options, answer, explain)
end

local function value_of(hole, board)
    return evaluator.evaluate(kit.join(cards.parse_list(hole), cards.parse_list(board)))
end

local function showdown(_, hand)
    local board = board_of(hand, 5)
    local mine, theirs = value_of(hand.hero, board), value_of(hand.rival, board)
    local answer = mine > theirs and "a" or "b"
    local options = {
        { id = "a", label = kit.text("ex.hand_compare.handA") },
        { id = "b", label = kit.text("ex.hand_compare.handB") },
        { id = "split", label = kit.text("ex.hand_compare.split"), mistake = "reading" },
    }
    options[answer == "a" and 2 or 1].mistake = "reading"
    local scene = { hands = { { id = "a", cards = hand.hero }, { id = "b", cards = hand.rival } }, board = board }
    local explain = kit.text("ex.first_hand.showdown.explain." .. hand.id)
    return built(scene, "ex.first_hand.showdown.ask", options, answer, explain)
end

local LEVELS = { preflop, flop, turn, river, showdown }

function family.build(level, rng, n)
    return LEVELS[level](rng, HANDS[n])
end

return family
