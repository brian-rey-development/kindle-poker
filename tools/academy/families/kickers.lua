local cards = require("poker/core/cards")
local kit = require("academy/kit")

local family = { id = "kickers" }

family.counts = { 20, 30, 30, 20, 20 }

local FIRST_PAIR_KICKER = 3
local LAST_CARD = kit.HAND_SIZE
local MIN_OPTIONS = 3
-- In these slots a card that is in both hands outranks the answer, so picking the biggest card fails.
local OUTRANKED = { true, false, true, true, false, true, true, false, true, true }
-- The exercises of each level whose answer is a tie, over every ten.
local TIES = {
    [2] = { slots = { false, false, false, true, false, false, false, false, false, false }, categories = { "pair" } },
    [3] = { slots = { false, false, false, false, false, false, true, false, false, false },
        categories = { "two_pair", "trips" } },
    [5] = { slots = kit.MIXED, categories = { "pair", "two_pair", "trips" } },
}

local function one_of(category, list)
    for _, name in ipairs(list) do
        if name == category then return true end
    end
    return false
end

local function holds(list, card)
    for _, held in ipairs(list) do
        if held == card then return true end
    end
    return false
end

-- One hand wins on a card from its own hole, at a position the level accepts.
local function fight(spot, categories, accepts)
    if spot.a.value == spot.b.value or not one_of(spot.a.category, categories) then return false end
    return accepts(spot.at) and holds(spot.winner.hole, spot.winner.made.best[spot.at])
end

local function top_hole_rank(side)
    return math.max(cards.rank(side.hole[1]), cards.rank(side.hole[2]))
end

-- The hole cards differ, but none of the difference reaches the five that count.
local function hidden_tie(spot, categories)
    return spot.a.value == spot.b.value and one_of(spot.a.category, categories)
        and top_hole_rank(spot.a) ~= top_hole_rank(spot.b)
end

local function any_position()
    return true
end

local LEVELS = {
    function(spot) return fight(spot, { "pair" }, function(at) return at == FIRST_PAIR_KICKER end) end,
    function(spot) return fight(spot, { "pair" }, function(at) return at > FIRST_PAIR_KICKER end) end,
    function(spot, n) return fight(spot, { kit.rotate({ "two_pair", "trips" }, n) }, any_position) end,
    function(spot, n)
        return fight(spot, { kit.rotate({ "flush", "high_card" }, n) }, function(at) return at > 1 end)
    end,
    function(spot)
        return fight(spot, { "pair", "trips", "high_card" }, function(at) return at == LAST_CARD end)
    end,
}

local function card_option(card, mistake, why)
    return { label = kit.text("ex.kickers.card", { card = kit.cards({ card }) }), mistake = mistake, why = why }
end

local function none_option(mistake)
    return { label = kit.text("ex.kickers.none"), mistake = mistake }
end

-- Keeps the first option of each rank, because two cards of one rank read as the same answer.
local function distinct(candidates, taken)
    local seen, out = {}, {}
    if taken then seen[cards.rank(taken)] = true end
    for _, candidate in ipairs(candidates) do
        local rank = cards.rank(candidate.card)
        if not seen[rank] then
            seen[rank] = true
            out[#out + 1] = card_option(candidate.card, candidate.mistake, candidate.why)
        end
    end
    return out
end

-- The highest card that is in both best hands, skipping the rank of the right answer.
local function shared_card(first, second, skip)
    local found
    for _, card in ipairs(first) do
        local higher = not found or cards.rank(card) > cards.rank(found)
        if higher and holds(second, card) and cards.rank(card) ~= cards.rank(skip) then found = card end
    end
    return found
end

-- The biggest hole card above the right answer, so that picking the biggest card on offer does not work.
local function decoy(spot, card)
    local found
    for _, hole in ipairs(kit.join(spot.a.hole, spot.b.hole)) do
        if cards.rank(hole) > cards.rank(found or card) then found = hole end
    end
    return found
end

local function decided_wrongs(spot)
    local winner, loser = spot.winner.made.best, spot.loser.made.best
    local candidates = { { card = loser[spot.at], mistake = "reading" } }
    local shared = shared_card(winner, loser, winner[spot.at])
    if shared then
        candidates[#candidates + 1] = { card = shared, mistake = "concept", why = kit.text("ex.kickers.why.shared") }
    end
    local bigger = decoy(spot, winner[spot.at])
    if bigger then candidates[#candidates + 1] = { card = bigger, mistake = "concept" } end
    local wrongs = distinct(candidates, winner[spot.at])
    wrongs[#wrongs + 1] = none_option("reading")
    return wrongs
end

local function decided(spot)
    local winner, loser = spot.winner.made.best, spot.loser.made.best
    local card, low = winner[spot.at], loser[spot.at]
    local explain = kit.text("ex.kickers.explain", {
        made = kit.hand(winner), high = kit.cards({ card }), low = kit.cards({ low }),
        winner = spot.winner == spot.a and "A" or "B",
    })
    return card_option(card), decided_wrongs(spot), explain, cards.text({ card, low })
end

local function higher_hole(side)
    local first, second = side.hole[1], side.hole[2]
    return cards.rank(first) > cards.rank(second) and first or second
end

local function tied(spot)
    local why = kit.text("ex.kickers.why.outside")
    local wrongs = distinct({
        { card = higher_hole(spot.a), mistake = "concept", why = why },
        { card = higher_hole(spot.b), mistake = "concept", why = why },
        { card = spot.a.made.best[1], mistake = "concept", why = why },
    })
    return none_option(), wrongs, kit.text("ex.kickers.explainTie", { made = kit.hand(spot.a.made.best) })
end

local function matchup(rng)
    local spot = kit.matchup(rng)
    if not kit.same_name(spot.a.made, spot.b.made) then return nil end
    local a_wins = spot.a.value > spot.b.value
    spot.winner, spot.loser = a_wins and spot.a or spot.b, a_wins and spot.b or spot.a
    spot.at = kit.deciding(spot.a.made.best, spot.b.made.best)
    return spot
end

local function outranked(spot)
    local answer = spot.winner.made.best[spot.at]
    local shared = shared_card(spot.winner.made.best, spot.loser.made.best, answer)
    return shared ~= nil and cards.rank(shared) > cards.rank(answer)
end

local function wanted(level, spot, n)
    local tie = TIES[level]
    if tie and kit.rotate(tie.slots, n) then return hidden_tie(spot, tie.categories) end
    if not LEVELS[level](spot, n) then return false end
    return not kit.rotate(OUTRANKED, n) or outranked(spot)
end

function family.build(level, rng, n)
    local spot = matchup(rng)
    if not spot or not wanted(level, spot, n) then return nil end
    local build = spot.a.value == spot.b.value and tied or decided
    local right, wrongs, explain, mark = build(spot)
    if #wrongs + 1 < MIN_OPTIONS then return nil end
    local options, answer = kit.options(rng, right, wrongs)
    local step = kit.choice(kit.text("ex.kickers.ask"), options, answer, explain)
    step.mark = mark
    return { scene = kit.matchup_scene(spot), steps = { step } }
end

return family
