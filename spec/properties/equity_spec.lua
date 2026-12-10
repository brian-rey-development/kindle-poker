local cards = require("poker/core/cards")
local clock = require("poker/core/clock")
local combo_index = require("support/combo_index")
local combos = require("poker/core/combos")
local equity = require("poker/core/equity")
local evaluator = require("poker/core/evaluator")
local gen = require("support/gen")

local EXACT_TOLERANCE = 1e-9
local SAMPLE_CAP = 1500
local SYMMETRY_SAMPLES = 20000
local STDERRS = 4
local MIN_TOLERANCE = 0.01
local DECK_SIZE = 52

local function known_set(...)
    local known = {}
    for _, list in ipairs({ ... }) do
        for _, card in ipairs(list) do
            known[card] = true
        end
    end
    return known
end

-- keep is a combo that the range must hold, so that several ranges always have a deal in common.
local function concat(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, card in ipairs(list) do
            out[#out + 1] = card
        end
    end
    return out
end

local function random_range(r, size, blocked, keep)
    local range, added = {}, 0
    if keep then
        range[combo_index.of(keep[1], keep[2])], added = gen.int(r, 1, 5), 1
    end
    while added < size do
        local c1, c2 = unpack(gen.cards(r, 2, blocked))
        local index = combo_index.of(c1, c2)
        if not range[index] then
            range[index] = gen.int(r, 1, 5)
            added = added + 1
        end
    end
    return range
end

local function single(c1, c2)
    return { [combo_index.of(c1, c2)] = 1 }
end

local function pair_list(live)
    local out = {}
    for i = 1, #live - 1 do
        for j = i + 1, #live do
            out[#out + 1] = { live[i], live[j], 1 }
        end
    end
    return out
end

local function weighted_list(range, known)
    local out = {}
    for index, weight in pairs(range) do
        local c1, c2 = combos.cards(index)
        if not known[c1] and not known[c2] then
            out[#out + 1] = { c1, c2, weight }
        end
    end
    table.sort(out, function(a, b)
        return combo_index.of(a[1], a[2]) < combo_index.of(b[1], b[2])
    end)
    return out
end

local function live_cards(known)
    local live = {}
    for card = 0, DECK_SIZE - 1 do
        if not known[card] then
            live[#live + 1] = card
        end
    end
    return live
end

-- Plain enumeration of every deal, scored with the generic evaluator path and not with evaluate7.
local function brute_force(hero, board, opponents, dead)
    local known = known_set(hero, board, dead or {})
    local live = live_cards(known)
    local lists = {}
    for i, opponent in ipairs(opponents) do
        lists[i] = opponent == "random" and pair_list(live) or weighted_list(opponent, known)
    end
    local totals = { weight = 0, share = 0, win = 0, tie = 0 }
    local used, picked = {}, {}
    local function score(full_board, weight)
        local mine = evaluator.evaluate({ hero[1], hero[2], unpack(full_board) })
        local ties, beaten = 0, false
        for _, hole in ipairs(picked) do
            local value = evaluator.evaluate({ hole[1], hole[2], unpack(full_board) })
            beaten = beaten or value > mine
            ties = ties + (value == mine and 1 or 0)
        end
        local share = beaten and 0 or 1 / (ties + 1)
        totals.weight, totals.share = totals.weight + weight, totals.share + weight * share
        totals.win = totals.win + (share == 1 and weight or 0)
        totals.tie = totals.tie + ((share > 0 and share < 1) and weight or 0)
    end
    local function complete(full_board, from, weight)
        if #full_board == 5 then
            return score(full_board, weight)
        end
        for i = from, #live do
            if not used[live[i]] then
                full_board[#full_board + 1] = live[i]
                complete(full_board, i + 1, weight)
                full_board[#full_board] = nil
            end
        end
    end
    local function choose(index, weight)
        if index > #lists then
            return complete({ unpack(board) }, 1, weight)
        end
        for _, hole in ipairs(lists[index]) do
            if not used[hole[1]] and not used[hole[2]] then
                used[hole[1]], used[hole[2]], picked[index] = true, true, hole
                choose(index + 1, weight * hole[3])
                used[hole[1]], used[hole[2]] = nil, nil
            end
        end
    end
    choose(1, 1)
    return { equity = totals.share / totals.weight, win = totals.win / totals.weight, tie = totals.tie / totals.weight }
end

local function must(result, err)
    assert(result, "estimate failed with " .. gen.inspect(err))
    return result
end

-- Returns the four suits in random order and the map that swaps the first two and fixes the others.
local function suit_swap(r)
    local suits = gen.shuffle(r, { 0, 1, 2, 3 })
    return suits, { [suits[1]] = suits[2], [suits[2]] = suits[1], [suits[3]] = suits[3], [suits[4]] = suits[4] }
end

local function run(opts)
    local result, err = equity.estimate({
        hero = opts.hero, board = opts.board, opponents = opts.opponents, dead = opts.dead,
        budget_ms = opts.budget_ms or 1000, rng = opts.rng or gen.rng(1, "equity"), clock = clock.stepping(),
        exact = opts.exact, max_samples = opts.max_samples,
    })
    return result, err
end

local function assert_close(expected, actual, tolerance, what)
    assert.is_true(math.abs(expected - actual) <= tolerance,
        string.format("%s: expected %.9f, got %.9f", what, expected, actual))
end

local function describe_case(hero, board, opponents)
    return "hero " .. gen.card_text(hero) .. " board " .. gen.card_text(board) .. " opponents " .. #opponents
end

-- Spots small enough that the estimator must enumerate every deal on its own.
local function exact_spot(r)
    local shape = r:next_int(4)
    local hero = gen.hand(r, 2)
    if shape == 1 then
        return hero, gen.board(r, 5, hero), { "random" }
    end
    if shape == 2 then
        local board = gen.board(r, 5, hero)
        return hero, board, { random_range(r, gen.int(r, 1, 60), concat(hero, board)) }
    end
    if shape == 3 then
        local board = gen.board(r, 5, hero)
        local blocked = concat(hero, board)
        local four = gen.cards(r, 4, blocked)
        local keep_a, keep_b = { four[1], four[2] }, { four[3], four[4] }
        return hero, board, { random_range(r, gen.int(r, 1, 25), blocked, keep_a),
            random_range(r, gen.int(r, 1, 25), blocked, keep_b) }
    end
    local board = gen.board(r, 4, hero)
    return hero, board, { random_range(r, gen.int(r, 1, 18), concat(hero, board)) }
end

describe("equity properties", function()
    it("matches a brute-force count over the evaluator when every deal can be enumerated", function()
        local checked = 0
        gen.property("exact enumeration equals brute force", { cases = 120 }, function(r, ctx)
            local hero, board, opponents = exact_spot(r)
            ctx.case = describe_case(hero, board, opponents)
            local expected = brute_force(hero, board, opponents)
            local result = must(run({ hero = hero, board = board, opponents = opponents }))
            assert.is_true(result.exact)
            assert_close(expected.equity, result.equity, EXACT_TOLERANCE, "equity")
            assert_close(expected.win, result.win, EXACT_TOLERANCE, "win")
            assert_close(expected.tie, result.tie, EXACT_TOLERANCE, "tie")
            checked = checked + 1
        end)
        assert.is_true(checked > 0)
    end)

    it("keeps every figure in range, whatever the street, the opponents and the sample size", function()
        gen.property("equity figures stay in range", { cases = 200 }, function(r, ctx)
            local hero = gen.hand(r, 2)
            local board = gen.board(r, gen.pick(r, { 0, 3, 4, 5 }), hero)
            local opponents = {}
            for i = 1, gen.int(r, 1, 3) do
                local held = concat(hero, board)
                opponents[i] = gen.chance(r, 50) and "random" or random_range(r, gen.int(r, 3, 80), held)
            end
            ctx.case = describe_case(hero, board, opponents)
            local result = must(run({ hero = hero, board = board, opponents = opponents, exact = false,
                max_samples = gen.int(r, 64, SAMPLE_CAP), rng = gen.rng(ctx.seed, "samples") }))
            assert.is_true(result.win >= 0 and result.tie >= 0)
            assert.is_true(result.win + result.tie <= 1 + EXACT_TOLERANCE)
            assert.is_true(result.equity >= result.win - EXACT_TOLERANCE)
            assert.is_true(result.equity <= result.win + result.tie + EXACT_TOLERANCE)
            assert.is_true(result.equity >= 0 and result.equity <= 1)
            assert.is_true(result.stderr >= 0 and result.samples > 0)
        end)
    end)

    it("shares the whole pot between the players of a known matchup", function()
        gen.property("equities of known hands add up to one", { cases = 100 }, function(r, ctx)
            local players = gen.int(r, 2, 4)
            local holes = {}
            local deal = gen.cards(r, players * 2 + 5)
            for p = 1, players do
                holes[p] = { deal[p * 2 - 1], deal[p * 2] }
            end
            local board = { unpack(deal, players * 2 + 1, players * 2 + gen.pick(r, { 3, 4, 5 })) }
            ctx.case = gen.inspect({ board = gen.card_text(board), players = players })
            local sum = 0
            for p = 1, players do
                local opponents = {}
                for q = 1, players do
                    if q ~= p then
                        opponents[#opponents + 1] = single(holes[q][1], holes[q][2])
                    end
                end
                local result = must(run({ hero = holes[p], board = board, opponents = opponents }))
                assert.is_true(result.exact)
                sum = sum + result.equity
            end
            assert_close(1, sum, EXACT_TOLERANCE, "sum of equities")
        end)
    end)

    it("gives mirror-image hands exactly one half when the board is symmetric", function()
        gen.property("symmetric matchups split evenly", { cases = 120 }, function(r, ctx)
            local suits, swapped = suit_swap(r)
            local ranks = gen.shuffle(r, { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 })
            local second_suit = gen.pick(r, { suits[1], suits[2] })
            local hero = { cards.make(ranks[1], suits[1]), cards.make(ranks[2], second_suit) }
            local villain = gen.permute_suits(swapped, hero)
            local board = {}
            local wanted = gen.pick(r, { 3, 4, 5 })
            for _, card in ipairs(gen.cards(r, 52, concat(hero, villain))) do
                local suit = cards.suit(card)
                if #board < wanted and (suit == suits[3] or suit == suits[4]) then
                    board[#board + 1] = card
                end
            end
            ctx.case = "hero " .. gen.card_text(hero) .. " villain " .. gen.card_text(villain) .. " board "
                .. gen.card_text(board)
            assert.is_true(#board >= 3, "the generator could not build a symmetric board")
            local result = must(run({ hero = hero, board = board, opponents = { single(villain[1], villain[2]) } }))
            assert.is_true(result.exact)
            assert_close(0.5, result.equity, EXACT_TOLERANCE, "equity")
        end)
    end)

    it("estimates a preflop mirror matchup as a coin flip within sampling error", function()
        gen.property("preflop mirror matchup", { cases = 25 }, function(r, ctx)
            local suits, swapped = suit_swap(r)
            local high, low = gen.int(r, 1, 12), gen.int(r, 0, 11)
            local hero = { cards.make(high, suits[1]), cards.make(low == high and 0 or low, suits[1]) }
            local villain = gen.permute_suits(swapped, hero)
            ctx.case = "hero " .. gen.card_text(hero) .. " villain " .. gen.card_text(villain)
            local result = must(run({ hero = hero, board = {}, opponents = { single(villain[1], villain[2]) },
                exact = false, max_samples = SYMMETRY_SAMPLES, budget_ms = math.huge,
                rng = gen.rng(ctx.seed, "mirror") }))
            assert_close(0.5, result.equity, math.max(STDERRS * result.stderr, MIN_TOLERANCE), "equity")
        end)
    end)

    it("does not depend on the order of the hero cards, the board cards or the opponents", function()
        gen.property("order invariance of the inputs", { cases = 80 }, function(r, ctx)
            local hero, board, opponents = exact_spot(r)
            ctx.case = describe_case(hero, board, opponents)
            local first = must(run({ hero = hero, board = board, opponents = opponents }))
            local reversed = {}
            for i = #opponents, 1, -1 do
                reversed[#reversed + 1] = opponents[i]
            end
            local second = must(run({ hero = gen.shuffle(r, hero), board = gen.shuffle(r, board),
                opponents = reversed }))
            assert_close(first.equity, second.equity, EXACT_TOLERANCE, "equity")
        end)
    end)

    it("refuses repeated cards and impossible ranges instead of returning a number", function()
        gen.property("equity input checks", {}, function(r, ctx)
            local hero = gen.hand(r, 2)
            local board = gen.board(r, 3, hero)
            ctx.case = describe_case(hero, board, { "random" })
            local ok = pcall(run, { hero = hero, board = { hero[1], board[2], board[3] }, opponents = { "random" } })
            assert.is_false(ok, "a card that is both in the hand and on the board was accepted")
            ok = pcall(run, { hero = { hero[1], hero[1] }, board = {}, opponents = { "random" } })
            assert.is_false(ok, "the same card twice in the hero hand was accepted")
            local blocked = single(hero[1], hero[2])
            local result, err = run({ hero = hero, board = board, opponents = { blocked } })
            assert.is_nil(result)
            assert.are.equal("empty_range", err.code)
        end)
    end)
end)
