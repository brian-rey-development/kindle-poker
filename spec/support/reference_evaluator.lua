-- Slow, obviously correct evaluator. It is the oracle for the fast one and stands in for it
-- in engine tests until core/evaluator exists. Only the ordering of values is meaningful.
local cards = require("poker/core/cards")

local reference = {}

local CATEGORY_WEIGHT = 15 ^ 5
local CATEGORIES = { "high_card", "pair", "two_pair", "trips", "straight", "flush",
    "full_house", "quads", "straight_flush" }
local ACE, FIVE = 12, 3

local function straight_high(ranks_desc)
    local present = {}
    for _, r in ipairs(ranks_desc) do present[r] = true end
    for high = ACE, FIVE, -1 do
        local ok = true
        for r = high - 4, high do
            local rr = r < 0 and ACE or r
            if not present[rr] then ok = false break end
        end
        if ok then return high end
    end
end

local function groups_of(hand)
    local counts = {}
    for _, c in ipairs(hand) do
        local r = cards.rank(c)
        counts[r] = (counts[r] or 0) + 1
    end
    local groups = {}
    for r, n in pairs(counts) do groups[#groups + 1] = { rank = r, count = n } end
    table.sort(groups, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.rank > b.rank
    end)
    return groups
end

local function score(category, tiebreak)
    local value = (category - 1) * CATEGORY_WEIGHT
    for i = 1, 5 do value = value + (tiebreak[i] or 0) * 15 ^ (5 - i) end
    return value
end

local function evaluate5(hand)
    local groups = groups_of(hand)
    local ranks = {}
    for _, g in ipairs(groups) do ranks[#ranks + 1] = g.rank end
    local flush = true
    for i = 2, 5 do
        if cards.suit(hand[i]) ~= cards.suit(hand[1]) then flush = false end
    end
    local high = #groups == 5 and straight_high(ranks) or nil
    if flush and high then return score(9, { high }) end
    if groups[1].count == 4 then return score(8, ranks) end
    if groups[1].count == 3 and groups[2].count == 2 then return score(7, ranks) end
    if flush then return score(6, ranks) end
    if high then return score(5, { high }) end
    if groups[1].count == 3 then return score(4, ranks) end
    if groups[1].count == 2 and groups[2].count == 2 then return score(3, ranks) end
    if groups[1].count == 2 then return score(2, ranks) end
    return score(1, ranks)
end

function reference.evaluate(hand)
    if #hand == 5 then return evaluate5(hand) end
    local best, n = -1, #hand
    local pick = {}
    local function choose(start, depth)
        if depth > 5 then
            local v = evaluate5(pick)
            if v > best then best = v end
            return
        end
        for i = start, n - (5 - depth) do
            pick[depth] = hand[i]
            choose(i + 1, depth + 1)
        end
    end
    choose(1, 1)
    return best
end

function reference.category(value)
    return CATEGORIES[math.floor(value / CATEGORY_WEIGHT) + 1]
end

return reference
