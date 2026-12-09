local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")

local best_hand = {}

local MAX_ATTEMPTS = 100

local function cards_text(list)
    local parts = {}
    for i, card in ipairs(list) do
        parts[i] = cards.format(card)
    end
    return table.concat(parts, " ")
end

local function seven(hole, board)
    return { hole[1], hole[2], board[1], board[2], board[3], board[4], board[5] }
end

local function value_of(hole, board)
    return evaluator.evaluate(seven(hole, board))
end

local function deal(rng)
    local deck = cards.shuffle(cards.deck(), rng)
    return {
        board = { deck[1], deck[2], deck[3], deck[4], deck[5] },
        a = { deck[6], deck[7] },
        b = { deck[8], deck[9] },
    }
end

local function build(spot)
    local winner = value_of(spot.a, spot.board) > value_of(spot.b, spot.board) and "a" or "b"
    return {
        kind = "best_hand",
        prompt = {
            key = "coach.drill.best_hand.prompt",
            params = { board = cards_text(spot.board), handA = cards_text(spot.a), handB = cards_text(spot.b) },
        },
        spot = spot,
        options = {
            { id = "a", label_key = "coach.drill.option.hand_a" },
            { id = "b", label_key = "coach.drill.option.hand_b" },
        },
        answer = winner,
    }
end

function best_hand.generate(rng)
    for _ = 1, MAX_ATTEMPTS do
        local spot = deal(rng)
        if value_of(spot.a, spot.board) ~= value_of(spot.b, spot.board) then
            return build(spot)
        end
    end
    error("best_hand: no decided spot found")
end

local function named(hole, board, translate)
    return evaluator.render(evaluator.describe(seven(hole, board)), translate)
end

function best_hand.explain(drill, translate)
    local spot = drill.spot
    local loser = drill.answer == "a" and "b" or "a"
    return {
        key = "coach.drill.best_hand.explain",
        params = {
            winner = drill.answer:upper(),
            winnerHand = named(spot[drill.answer], spot.board, translate),
            loserHand = named(spot[loser], spot.board, translate),
        },
    }
end

return best_hand
