local cards = require("poker/core/cards")
local kit = require("academy/kit")
local odds = require("academy/odds")

local family = { id = "chances" }

local FLOP, TURN = 3, 4
local ONE_CARD, TWO_CARDS = 2, 4
local MAX_TIES = 0.02
local DRAWS = { "flush", "open", "gutshot", "open", "flush", "gutshot", "combo", "open", "flush", "gutshot" }

local function about(value)
    return kit.text("ex.starting_hands.share.option", { share = value })
end

local function percent_options(rng, right, slips)
    local seen, wrongs = { [right] = true }, {}
    for _, slip in ipairs(slips) do
        local value = slip[1]
        if #wrongs < 3 and value > 0 and value < 100 and not seen[value] then
            seen[value] = true
            wrongs[#wrongs + 1] = { label = about(value), mistake = slip[2] }
        end
    end
    return kit.options(rng, { label = about(right) }, wrongs)
end

-- The rule of two and four: each out is worth about 2% per card still to come.
local function rule_exercise(rng, spot, per_out, ask)
    local right = spot.outs * per_out
    local other = per_out == ONE_CARD and TWO_CARDS or ONE_CARD
    local slips = { { spot.outs * other, "concept" }, { spot.outs, "math" }, { right * 2, "math" },
        { 50, "concept" }, { 75, "concept" } }
    local options, answer = percent_options(rng, right, slips)
    local key = per_out == ONE_CARD and "ex.chances.explain.turn" or "ex.chances.explain.flop"
    local explain = kit.text(key, { count = spot.outs, share = right })
    return { scene = odds.scene(spot), steps = { kit.choice(ask, options, answer, explain) } }
end

local function one_card(rng, n)
    local spot = odds.draw(rng, TURN, kit.rotate(DRAWS, n))
    if not spot then return nil end
    return rule_exercise(rng, spot, ONE_CARD, kit.text("ex.chances.turn.ask", { count = spot.outs }))
end

local function two_cards(rng, n)
    local spot = odds.draw(rng, FLOP, kit.rotate(DRAWS, n))
    if not spot then return nil end
    return rule_exercise(rng, spot, TWO_CARDS, kit.text("ex.chances.flop.ask", { count = spot.outs }))
end

local function count_first(rng, n)
    local on_flop = kit.rotate(kit.MIXED, n)
    local spot = odds.draw(rng, on_flop and FLOP or TURN, kit.rotate(DRAWS, n))
    if not spot then return nil end
    local ask = on_flop and "ex.chances.find.flop" or "ex.chances.find.turn"
    return rule_exercise(rng, spot, on_flop and TWO_CARDS or ONE_CARD, kit.text(ask))
end

local function on_the_flop(rng)
    local board, a, b = kit.deal(rng, FLOP, kit.HOLE_SIZE, kit.HOLE_SIZE)
    local made_a, made_b = kit.category(kit.join(a, board)), kit.category(kit.join(b, board))
    if made_a == "high_card" and made_b == "high_card" then return nil end
    return { a = a, b = b, board = board, made_a = made_a, made_b = made_b }
end

local function scene_of(spot)
    return {
        hands = { { id = "a", cards = cards.text(spot.a) }, { id = "b", cards = cards.text(spot.b) } },
        board = cards.text(spot.board),
    }
end

local function whole(share)
    return math.floor(share * 100 + 0.5)
end

local CLEAR, TRAP = 0.65, 0.54

-- In a trap the hand that is behind on the flop is the one that wins more often.
local function who_is_ahead(rng, n)
    local spot = on_the_flop(rng)
    if not spot or spot.made_a == spot.made_b then return nil end
    local share, ties = odds.exact(spot.a, spot.b, spot.board)
    if ties > MAX_TIES then return nil end
    local winner = share > 0.5 and "a" or "b"
    local best = math.max(share, 1 - share)
    local behind = kit.STRENGTH[spot.made_a] > kit.STRENGTH[spot.made_b] and "b" or "a"
    local trap = kit.rotate(kit.MIXED, n)
    if trap ~= (winner == behind) or best < (trap and TRAP or CLEAR) then return nil end
    local options = {
        { id = "a", label = kit.text("ex.hand_compare.handA") },
        { id = "b", label = kit.text("ex.hand_compare.handB") },
    }
    options[winner == "a" and 2 or 1].mistake = trap and "concept" or "reading"
    local key = trap and "ex.chances.ahead.trap" or "ex.chances.ahead.clear"
    local explain = kit.text(key, { winner = winner:upper(), share = whole(best) })
    local step = kit.choice(kit.text("ex.chances.ahead.ask"), options, winner, explain)
    return { scene = scene_of(spot), steps = { step } }
end

local BUCKETS = { 20, 50, 80 }
local TARGETS = { 80, 20, 50, 20, 80, 50, 80, 50, 20, 80 }
local TOLERANCE = 0.07

local function how_often(rng, n)
    local spot = on_the_flop(rng)
    if not spot then return nil end
    local target = kit.rotate(TARGETS, n)
    local share, ties = odds.exact(spot.a, spot.b, spot.board)
    if ties > MAX_TIES or math.abs(share - target / 100) > TOLERANCE then return nil end
    local wrongs = {}
    for _, bucket in ipairs(BUCKETS) do
        if bucket ~= target then wrongs[#wrongs + 1] = { label = about(bucket), mistake = "math" } end
    end
    local options, answer = kit.options(rng, { label = about(target) }, wrongs)
    local explain = kit.text("ex.chances.share.explain", { share = whole(share) })
    local step = kit.choice(kit.text("ex.starting_hands.share.ask"), options, answer, explain)
    return { scene = scene_of(spot), steps = { step } }
end

local LEVELS = { one_card, two_cards, count_first, who_is_ahead, how_often }

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
