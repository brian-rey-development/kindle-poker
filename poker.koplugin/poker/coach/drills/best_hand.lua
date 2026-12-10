local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")
local search = require("poker/coach/drills/search")

local best_hand = {}

local function seven(hole, board)
    return { hole[1], hole[2], board[1], board[2], board[3], board[4], board[5] }
end

local function value_of(hole, board)
    return evaluator.evaluate(seven(hole, board))
end

local function deal(rng)
    local deck = cards.shuffle(cards.deck(), rng)
    local board_end = cards.BOARD_SIZE
    local a_end = board_end + cards.HAND_SIZE
    return {
        board = { unpack(deck, 1, board_end) },
        a = { unpack(deck, board_end + 1, a_end) },
        b = { unpack(deck, a_end + 1, a_end + cards.HAND_SIZE) },
    }
end

local function build(spot)
    local winner = value_of(spot.a, spot.board) > value_of(spot.b, spot.board) and "a" or "b"
    return {
        kind = "best_hand",
        prompt = {
            key = "coach.drill.best_hand.prompt",
            params = { board = cards.text(spot.board), handA = cards.text(spot.a), handB = cards.text(spot.b) },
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
    return search.first("best_hand", function()
        local spot = deal(rng)
        if value_of(spot.a, spot.board) ~= value_of(spot.b, spot.board) then
            return build(spot)
        end
    end)
end

local function named(hole, board, translate)
    return hand_description.render(hand_description.describe(seven(hole, board)), translate)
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
