local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local kit = require("academy/kit")
local odds = require("academy/odds")

local family = { id = "starting_hands" }

local ACE, DEUCE = cards.RANK_COUNT - 1, 0
local SAMPLES = 4000
-- The texts say how often a hand wins, which is only true when the pot is rarely split.
local MAX_TIES = 0.06

local function ranks_of(hole)
    local first, second = cards.rank(hole[1]), cards.rank(hole[2])
    return math.max(first, second), math.min(first, second)
end

local function suited(hole)
    return cards.suit(hole[1]) == cards.suit(hole[2])
end

-- Ace and two are left out, because a beginner cannot tell whether they count as connected.
local function kind_of(hole)
    local high, low = ranks_of(hole)
    if high == low then return "pair" end
    if high == ACE and low == DEUCE then return nil end
    local connected = high - low == 1
    if suited(hole) then return connected and "suitedConnector" or "suited" end
    return connected and "connector" or "offsuit"
end

local function class_name(hole)
    return combos.class_name(combos.class_of(hole[1], hole[2]))
end

local KINDS = {
    "pair", "suited", "offsuit", "suitedConnector", "connector",
    "suited", "pair", "connector", "offsuit", "suitedConnector",
}
local KIND_LABELS = {
    pair = "ex.starting_hands.kind.pair",
    suited = "ex.starting_hands.kind.suited",
    offsuit = "ex.starting_hands.kind.offsuit",
    suitedConnector = "ex.starting_hands.kind.suitedConnector",
    connector = "ex.starting_hands.kind.connector",
}
local KIND_EXPLAIN = {
    pair = "ex.starting_hands.explain.pair",
    suited = "ex.starting_hands.explain.suited",
    offsuit = "ex.starting_hands.explain.offsuit",
    suitedConnector = "ex.starting_hands.explain.suitedConnector",
    connector = "ex.starting_hands.explain.connector",
}

local function name_the_kind(rng, n)
    local hole = kit.deal(rng, kit.HOLE_SIZE)
    local kind = kind_of(hole)
    if kind ~= kit.rotate(KINDS, n) then return nil end
    local wrongs = {}
    for _, other in ipairs({ "pair", "suited", "offsuit", "suitedConnector", "connector" }) do
        if other ~= kind then wrongs[#wrongs + 1] = { label = kit.text(KIND_LABELS[other]), mistake = "reading" } end
    end
    local options, answer = kit.options(rng, { label = kit.text(KIND_LABELS[kind]) }, wrongs)
    local explain = kit.text(KIND_EXPLAIN[kind], { hand = class_name(hole) })
    local step = kit.choice(kit.text("ex.starting_hands.kind.ask"), options, answer, explain)
    return { scene = { hero = cards.text(hole) }, steps = { step } }
end

local WAYS = { 4, 6, 12, 16 }
local SHAPES = { "suited", "pair", "offsuit", "offsuit", "suited", "pair", "suited", "offsuit", "pair", "suited" }
local WAYS_EXPLAIN = {
    pair = "ex.starting_hands.ways.pair",
    suited = "ex.starting_hands.ways.suited",
    offsuit = "ex.starting_hands.ways.offsuit",
}

local function shape_of(hole)
    local high, low = ranks_of(hole)
    if high == low then return "pair" end
    return suited(hole) and "suited" or "offsuit"
end

local function count_the_ways(rng, n)
    local hole = kit.deal(rng, kit.HOLE_SIZE)
    local shape = shape_of(hole)
    if shape ~= kit.rotate(SHAPES, n) then return nil end
    local ways = #combos.class_combos(combos.class_of(hole[1], hole[2]))
    local wrongs = {}
    for _, count in ipairs(WAYS) do
        if count ~= ways then
            local label = kit.text("ex.starting_hands.ways.option", { count = count })
            wrongs[#wrongs + 1] = { label = label, mistake = "math" }
        end
    end
    local right = { label = kit.text("ex.starting_hands.ways.option", { count = ways }) }
    local options, answer = kit.options(rng, right, wrongs)
    local name = class_name(hole)
    local explain = kit.text(WAYS_EXPLAIN[shape], { hand = name, count = ways })
    local step = kit.choice(kit.text("ex.starting_hands.ways.ask", { hand = name }), options, answer, explain)
    return { scene = { hero = cards.text(hole) }, steps = { step } }
end

local function above(first, second)
    local _, low = ranks_of(first)
    local high = ranks_of(second)
    return low > high
end

local ARCHETYPES = {
    -- Two pairs of different size.
    pairs = function(a, b)
        return kind_of(a) == "pair" and kind_of(b) == "pair" and ranks_of(a) ~= ranks_of(b)
    end,
    -- The same top card with a different second card.
    dominated = function(a, b)
        local high_a, low_a = ranks_of(a)
        local high_b, low_b = ranks_of(b)
        return high_a == high_b and low_a ~= low_b and high_a ~= low_a and high_b ~= low_b
    end,
    -- A pair against two smaller cards.
    pairOver = function(a, b)
        return (kind_of(a) == "pair" and kind_of(b) ~= "pair" and above(a, b))
            or (kind_of(b) == "pair" and kind_of(a) ~= "pair" and above(b, a))
    end,
    -- A pair against two bigger cards.
    race = function(a, b)
        return (kind_of(a) == "pair" and kind_of(b) ~= "pair" and above(b, a))
            or (kind_of(b) == "pair" and kind_of(a) ~= "pair" and above(a, b))
    end,
    -- Two bigger cards against two smaller ones.
    bigCards = function(a, b)
        return kind_of(a) ~= "pair" and kind_of(b) ~= "pair" and (above(a, b) or above(b, a))
    end,
}

local function duel(rng, archetype)
    local a, b = kit.deal(rng, kit.HOLE_SIZE, kit.HOLE_SIZE)
    if not (kind_of(a) and kind_of(b) and ARCHETYPES[archetype](a, b)) then return nil end
    local share, ties = odds.sampled(a, b, rng, SAMPLES)
    if ties > MAX_TIES then return nil end
    return { a = a, b = b, share = share, archetype = archetype }
end

local function duel_scene(spot)
    return { hands = { { id = "a", cards = cards.text(spot.a) }, { id = "b", cards = cards.text(spot.b) } } }
end

local function percent(share)
    return { pct = math.floor(share * 20 + 0.5) / 20 }
end

local FAVORITES = { "pairs", "dominated", "pairOver", "bigCards", "race" }
local FAVORITE_EXPLAIN = {
    pairs = "ex.starting_hands.favorite.pairs",
    dominated = "ex.starting_hands.favorite.dominated",
    pairOver = "ex.starting_hands.favorite.pairOver",
    bigCards = "ex.starting_hands.favorite.bigCards",
    race = "ex.starting_hands.favorite.race",
}
local CLEAR, RACE_EDGE = 0.58, 0.52

local function pick_the_favorite(rng, n)
    local spot = duel(rng, kit.rotate(FAVORITES, n))
    if not spot then return nil end
    local winner = spot.share > 0.5 and "a" or "b"
    local best = math.max(spot.share, 1 - spot.share)
    if best < (spot.archetype == "race" and RACE_EDGE or CLEAR) then return nil end
    local options = {
        { id = "a", label = kit.text("ex.hand_compare.handA") },
        { id = "b", label = kit.text("ex.hand_compare.handB") },
    }
    options[winner == "a" and 2 or 1].mistake = "concept"
    local params = { winner = winner:upper(), share = percent(best) }
    local explain = kit.text(FAVORITE_EXPLAIN[spot.archetype], params)
    local step = kit.choice(kit.text("ex.starting_hands.favorite.ask"), options, winner, explain)
    return { scene = duel_scene(spot), steps = { step } }
end

local TOLERANCE = 0.05

local function bucket_of(share, buckets)
    for _, bucket in ipairs(buckets) do
        if math.abs(share - bucket / 100) <= TOLERANCE then return bucket end
    end
end

local function guess(rng, archetype, buckets)
    local spot = duel(rng, archetype)
    local bucket = spot and bucket_of(spot.share, buckets)
    if not bucket then return nil end
    local wrongs = {}
    for _, other in ipairs(buckets) do
        if other ~= bucket then
            local label = kit.text("ex.starting_hands.share.option", { share = other })
            wrongs[#wrongs + 1] = { label = label, mistake = "concept" }
        end
    end
    local right = { label = kit.text("ex.starting_hands.share.option", { share = bucket }) }
    local options, answer = kit.options(rng, right, wrongs)
    local key = FAVORITE_EXPLAIN[archetype]
    local best = math.max(spot.share, 1 - spot.share)
    local params = { winner = spot.share > 0.5 and "A" or "B", share = percent(best) }
    local step = kit.choice(kit.text("ex.starting_hands.share.ask"), options, answer, kit.text(key, params))
    return { scene = duel_scene(spot), steps = { step } }
end

local WIDE = {
    { "pairs", 80 }, { "race", 50 }, { "pairs", 20 }, { "pairOver", 80 }, { "race", 50 },
    { "pairOver", 20 }, { "pairs", 80 }, { "pairOver", 80 }, { "pairs", 20 }, { "race", 50 },
}
local NARROW = {
    { "dominated", 70 }, { "race", 50 }, { "dominated", 30 }, { "bigCards", 70 }, { "race", 50 },
    { "bigCards", 30 }, { "dominated", 70 }, { "bigCards", 30 }, { "dominated", 30 }, { "bigCards", 70 },
}

local function guess_from(plan, buckets)
    return function(rng, n)
        local archetype, target = unpack(kit.rotate(plan, n))
        local built = guess(rng, archetype, buckets)
        if not built then return nil end
        local step = built.steps[1]
        for _, option in ipairs(step.options) do
            if option.id == step.answer and option.label.params.share == target then return built end
        end
    end
end

local LEVELS = {
    name_the_kind, count_the_ways, pick_the_favorite,
    guess_from(WIDE, { 20, 50, 80 }), guess_from(NARROW, { 30, 50, 70 }),
}

local function holes_of(scene)
    if scene.hero then return { cards.parse_list(scene.hero) } end
    return { cards.parse_list(scene.hands[1].cards), cards.parse_list(scene.hands[2].cards) }
end

-- Suits aside, so the same two starting hands are not asked twice.
function family.signature(exercise)
    local names = {}
    for i, hole in ipairs(holes_of(exercise.scene)) do names[i] = class_name(hole) end
    return exercise.steps[1].ask.key .. table.concat(names, " ")
end

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
