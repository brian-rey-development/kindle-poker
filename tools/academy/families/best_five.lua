local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")
local kit = require("academy/kit")

local family = { id = "best_five", counts = { 20, 30, 30, 20, 20 } }

local BOARD = 5
local BOARD_LEVEL = 5

local function without(hand, first, second)
    local out = {}
    for i, card in ipairs(hand) do
        if i ~= first and i ~= second then out[#out + 1] = card end
    end
    return out
end

-- Every five of the seven cards that make the best hand, found by dropping two at a time.
local function best_fives(seven)
    local best, out = evaluator.evaluate(seven), {}
    for first = 1, #seven - 1 do
        for second = first + 1, #seven do
            local five = without(seven, first, second)
            if evaluator.evaluate(five) == best then out[#out + 1] = five end
        end
    end
    return out
end

-- More candidates than places, so the player has to leave a good-looking card out.
local function has_surplus(spot)
    if spot.category == "two_pair" then return kit.groups_of(spot.seven, 2) == 3 end
    if spot.category == "full_house" then return kit.groups_of(spot.seven, 3) == 2 end
    if spot.category == "flush" then return spot.suited > BOARD end
    return spot.category == "straight" and #spot.accept > 1
end

local function hole_used(spot)
    local most = 0
    for _, five in ipairs(spot.accept) do
        local used = 0
        for _, card in ipairs(five) do
            if card == spot.hole[1] or card == spot.hole[2] then used = used + 1 end
        end
        most = math.max(most, used)
    end
    return most
end

local function board_plays(spot)
    return evaluator.evaluate(spot.board) == evaluator.evaluate(spot.seven)
end

local function one_card_plays(spot, n)
    if kit.rotate(kit.MIXED, n) then return board_plays(spot) end
    return not board_plays(spot) and hole_used(spot) == 1 and spot.category ~= "high_card"
end

local LEVELS = {
    { targets = { "straight", "flush" }, fits = function(spot) return #spot.accept == 1 and spot.suited <= BOARD end },
    { targets = { "two_pair", "trips" }, fits = function(spot) return kit.groups_of(spot.seven, 2) ~= 3 end },
    { targets = { "pair", "high_card" }, fits = function() return true end },
    { targets = { "two_pair", "flush", "straight", "full_house" }, fits = has_surplus },
    { fits = one_card_plays },
}

local function spot_of(rng)
    local hole, board = kit.deal(rng, kit.HOLE_SIZE, BOARD)
    local seven = kit.join(hole, board)
    return {
        hole = hole, board = board, seven = seven,
        suited = kit.longest_suit(seven), category = kit.category(seven),
    }
end

local function explain(spot, level)
    local made = hand_description.describe(spot.seven)
    if level ~= BOARD_LEVEL then
        local key = #spot.accept > 1 and "ex.best_five.explainAny" or "ex.best_five.explain"
        return kit.text(key, { made = kit.hand(made.best), five = kit.cards(made.best) })
    end
    local key = board_plays(spot) and "ex.best_five.explainBoard" or "ex.best_five.explainOne"
    return kit.text(key, { made = kit.hand(made.best) })
end

local function exercise(spot, level)
    local accept = {}
    for i, five in ipairs(spot.accept) do accept[i] = cards.text(five) end
    return {
        scene = { hero = cards.text(spot.hole), board = cards.text(spot.board) },
        steps = { {
            kind = "cards", pick = kit.HAND_SIZE, ask = kit.text("ex.best_five.ask"), accept = accept,
            explain = explain(spot, level),
        } },
    }
end

function family.build(level, rng, n)
    local rules = LEVELS[level]
    local spot = spot_of(rng)
    if rules.targets and spot.category ~= kit.rotate(rules.targets, n) then return nil end
    spot.accept = best_fives(spot.seven)
    if not rules.fits(spot, n) then return nil end
    return exercise(spot, level)
end

return family
