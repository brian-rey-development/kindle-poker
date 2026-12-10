local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local hand_description = require("poker/core/hand_description")
local gen = require("support/gen")
local reference = require("support/reference_evaluator")

local SEVEN, FIVE = 7, 5
local ACE, WHEEL_HIGH = 12, 3
local STRAIGHT_LENGTH = 5

local function subsets_of_five(hand)
    local out, pick = {}, {}
    local function choose(start, depth)
        if depth > FIVE then
            out[#out + 1] = { unpack(pick) }
            return
        end
        for i = start, #hand - (FIVE - depth) do
            pick[depth] = hand[i]
            choose(i + 1, depth + 1)
        end
    end
    choose(1, 1)
    return out
end

local function best_of_subsets(hand)
    local best = -1
    for _, subset in ipairs(subsets_of_five(hand)) do
        best = math.max(best, evaluator.evaluate(subset))
    end
    return best
end

local function sign(x)
    return x > 0 and 1 or (x < 0 and -1 or 0)
end

local function value_of(hand)
    return evaluator.evaluate7(unpack(hand))
end

-- A classifier written from the rules and not from the evaluator's tables: it only counts ranks and suits.
local function has_run(present)
    for high = WHEEL_HIGH, ACE do
        local complete = true
        for offset = 0, STRAIGHT_LENGTH - 1 do
            local rank = high - offset < 0 and ACE or high - offset
            complete = complete and present[rank] == true
        end
        if complete then
            return true
        end
    end
    return false
end

local function tallies(hand)
    local by_rank, by_suit, present = {}, {}, {}
    for _, card in ipairs(hand) do
        local rank, suit = cards.rank(card), cards.suit(card)
        by_rank[rank] = (by_rank[rank] or 0) + 1
        by_suit[suit] = by_suit[suit] or {}
        by_suit[suit][rank] = true
        by_suit[suit].count = (by_suit[suit].count or 0) + 1
        present[rank] = true
    end
    return by_rank, by_suit, present
end

local function count_ranks(by_rank, at_least)
    local n = 0
    for _, count in pairs(by_rank) do
        n = n + (count >= at_least and 1 or 0)
    end
    return n
end

local function suited_category(by_suit)
    for _, ranks in pairs(by_suit) do
        if ranks.count >= FIVE then
            return has_run(ranks) and "straight_flush" or "flush"
        end
    end
end

local function brute_category(hand)
    local by_rank, by_suit, present = tallies(hand)
    local suited = suited_category(by_suit)
    local pairs_or_better, trips_or_better = count_ranks(by_rank, 2), count_ranks(by_rank, 3)
    local quads = count_ranks(by_rank, 4)
    if suited == "straight_flush" then
        return suited
    end
    if quads > 0 then
        return "quads"
    end
    if trips_or_better >= 1 and pairs_or_better >= 2 then
        return "full_house"
    end
    if suited then
        return suited
    end
    if has_run(present) then
        return "straight"
    end
    if trips_or_better >= 1 then
        return "trips"
    end
    if pairs_or_better >= 2 then
        return "two_pair"
    end
    return pairs_or_better == 1 and "pair" or "high_card"
end

describe("evaluator properties", function()
    it("scores seven cards as the best of their 21 five-card subsets", function()
        gen.property("evaluate7 equals best of 21", { cases = 400 }, function(r, ctx)
            local hand, theme = gen.themed_hand(r, SEVEN)
            ctx.case = theme .. ": " .. cards.text(hand)
            assert.are.equal(best_of_subsets(hand), value_of(hand))
            assert.are.equal(value_of(hand), evaluator.evaluate(hand))
        end)
    end)

    it("does not depend on the order of the cards", function()
        gen.property("order invariance", {}, function(r, ctx)
            local hand = gen.themed_hand(r, SEVEN)
            local shuffled = gen.shuffle(r, hand)
            ctx.case = cards.text(hand) .. " | " .. cards.text(shuffled)
            assert.are.equal(value_of(hand), value_of(shuffled))
            assert.are.equal(evaluator.evaluate(hand), evaluator.evaluate(shuffled))
        end)
    end)

    it("does not depend on a renaming of the suits", function()
        gen.property("suit permutation invariance", {}, function(r, ctx)
            local hand = gen.themed_hand(r, SEVEN)
            local map = gen.suit_permutation(r)
            local renamed = gen.permute_suits(map, hand)
            ctx.case = cards.text(hand) .. " | " .. cards.text(renamed)
            assert.are.equal(value_of(hand), value_of(renamed))
        end)
    end)

    it("ranks hands in the same total order as the slow reference evaluator", function()
        gen.property("order agrees with the reference", {}, function(r, ctx)
            local a, b, c = gen.themed_hand(r, SEVEN), gen.themed_hand(r, SEVEN), gen.themed_hand(r, SEVEN)
            ctx.case = cards.text(a) .. " | " .. cards.text(b) .. " | " .. cards.text(c)
            local pairs_to_check = { { a, b }, { b, c }, { a, c } }
            for _, pair in ipairs(pairs_to_check) do
                local fast = sign(value_of(pair[1]) - value_of(pair[2]))
                local slow = sign(reference.evaluate(pair[1]) - reference.evaluate(pair[2]))
                assert.are.equal(slow, fast)
            end
            if value_of(a) < value_of(b) and value_of(b) < value_of(c) then
                assert.is_true(value_of(a) < value_of(c))
            end
        end)
    end)

    it("names the category a brute-force classifier names", function()
        local seen = {}
        gen.property("category matches the brute force", { cases = 500 }, function(r, ctx)
            local hand, theme = gen.themed_hand(r, gen.int(r, FIVE, SEVEN))
            ctx.case = theme .. ": " .. cards.text(hand)
            local category = evaluator.category(evaluator.evaluate(hand))
            seen[category] = true
            assert.are.equal(brute_category(hand), category)
        end)
        for _, category in ipairs({ "straight_flush", "quads", "full_house", "flush", "straight", "trips",
            "two_pair", "pair", "high_card" }) do
            assert.is_true(seen[category], "the generator never made " .. category)
        end
    end)

    it("never gains strength by losing a card", function()
        gen.property("dropping a card never helps", {}, function(r, ctx)
            local hand = gen.themed_hand(r, SEVEN)
            local dropped = { unpack(hand) }
            table.remove(dropped, gen.int(r, 1, #dropped))
            ctx.case = cards.text(hand) .. " minus one: " .. cards.text(dropped)
            assert.is_true(evaluator.evaluate(dropped) <= evaluator.evaluate(hand))
        end)
    end)

    it("describes a best five that is part of the hand and scores the same", function()
        gen.property("describe returns the best five", { cases = 200 }, function(r, ctx)
            local hand = gen.themed_hand(r, SEVEN)
            ctx.case = cards.text(hand)
            local description = hand_description.describe(hand)
            local inside = {}
            for _, card in ipairs(hand) do
                inside[card] = true
            end
            assert.are.equal(FIVE, #description.best)
            for _, card in ipairs(description.best) do
                assert.is_true(inside[card])
            end
            assert.are.equal(evaluator.evaluate(hand), evaluator.evaluate(description.best))
            assert.are.equal(evaluator.category(evaluator.evaluate(hand)), description.category)
        end)
    end)
end)
