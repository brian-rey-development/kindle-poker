local cards = require("poker/core/cards")
local kit = require("academy/kit")

local family = { id = "hand_compare" }

family.counts = { 20, 40, 40, 20, 20 }

local LAST_CARD = kit.HAND_SIZE
local FIRST_READING_LEVEL = 3
local WINNER_LABEL = { a = "A", b = "B" }

local function gap(spot)
    return math.abs(kit.STRENGTH[spot.a.category] - kit.STRENGTH[spot.b.category])
end

local function weaker(spot)
    return math.min(kit.STRENGTH[spot.a.category], kit.STRENGTH[spot.b.category])
end

local function kicker_fight(spot)
    return kit.same_name(spot.a.made, spot.b.made) and spot.a.value ~= spot.b.value
end

local LEVELS = {
    function(spot) return gap(spot) >= 2 end,
    function(spot) return gap(spot) == 1 and weaker(spot) >= kit.STRENGTH.two_pair end,
    function(spot) return gap(spot) == 0 and not kit.same_name(spot.a.made, spot.b.made) end,
    kicker_fight,
    function(spot, n)
        if kit.rotate(kit.MIXED, n) then return spot.a.value == spot.b.value end
        return kicker_fight(spot) and kit.deciding(spot.a.made.best, spot.b.made.best) == LAST_CARD
    end,
}

local function winner_of(spot)
    if spot.a.value == spot.b.value then return "split" end
    return spot.a.value > spot.b.value and "a" or "b"
end

local function explain_names(winner, best, other)
    local key = "ex.hand_compare.explainWin"
    if best.category == other.category then
        key = best.category == "full_house" and "ex.hand_compare.explainFull" or "ex.hand_compare.explainRank"
    end
    return kit.text(key, {
        winner = WINNER_LABEL[winner], best = kit.hand(best.made.best), other = kit.hand(other.made.best),
    })
end

local function explain_win(spot, winner)
    local best, other = spot[winner], spot[winner == "a" and "b" or "a"]
    if not kit.same_name(best.made, other.made) then return explain_names(winner, best, other) end
    local at = kit.deciding(best.made.best, other.made.best)
    return kit.text("ex.hand_compare.explainKicker", {
        winner = WINNER_LABEL[winner], made = kit.hand(best.made.best),
        winnerFive = kit.cards(best.made.best), loserFive = kit.cards(other.made.best),
        high = kit.cards({ best.made.best[at] }), low = kit.cards({ other.made.best[at] }),
    })
end

local function explain(spot, winner)
    if winner == "split" then
        return kit.text("ex.hand_compare.explainSplit", { made = kit.hand(spot.a.made.best) })
    end
    return explain_win(spot, winner)
end

local function why_wrong(spot, winner)
    if winner == "split" then return kit.text("ex.hand_compare.why.split") end
    if kit.same_name(spot.a.made, spot.b.made) then return kit.text("ex.hand_compare.why.kicker") end
end

local function options_for(spot, winner, level)
    local options = {
        { id = "a", label = kit.text("ex.hand_compare.handA") },
        { id = "b", label = kit.text("ex.hand_compare.handB") },
        { id = "split", label = kit.text("ex.hand_compare.split") },
    }
    for _, option in ipairs(options) do
        if option.id ~= winner then
            option.mistake = level < FIRST_READING_LEVEL and "concept" or "reading"
            option.why = why_wrong(spot, winner)
        end
    end
    return options
end

-- Two hands with the same ranks look like a trick question at every level but the tie one.
local function mirrored(spot)
    local a, b = spot.a.hole, spot.b.hole
    local ra, rb = { cards.rank(a[1]), cards.rank(a[2]) }, { cards.rank(b[1]), cards.rank(b[2]) }
    table.sort(ra)
    table.sort(rb)
    return ra[1] == rb[1] and ra[2] == rb[2]
end

-- The winning five, or every card either hand uses when they split.
local function winning_cards(spot, winner)
    if winner ~= "split" then return spot[winner].made.best end
    local out, seen = {}, {}
    for _, card in ipairs(kit.join(spot.a.made.best, spot.b.made.best)) do
        if not seen[card] then
            seen[card] = true
            out[#out + 1] = card
        end
    end
    return out
end

function family.build(level, rng, n)
    local spot = kit.matchup(rng)
    if mirrored(spot) or not LEVELS[level](spot, n) then return nil end
    local winner = winner_of(spot)
    local options = options_for(spot, winner, level)
    local step = kit.choice(kit.text("ex.hand_compare.ask"), options, winner, explain(spot, winner))
    step.mark = cards.text(winning_cards(spot, winner))
    return { scene = kit.matchup_scene(spot), steps = { step } }
end

return family
