local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local i18n = require("poker/i18n/init")
local reference = require("support/reference_evaluator")
local rng = require("poker/core/rng")

local SEED = 20261209
local RANDOM_PAIRS = 1500
local SHARED_BOARD_PAIRS = 1500
local ALLOCATION_RUNS = 100000
local ALLOCATION_TOLERANCE_KB = 8

local function hand(text)
    return assert(cards.parse_list(text))
end

local function value(text)
    return evaluator.evaluate(hand(text))
end

local function sign(x)
    return x > 0 and 1 or (x < 0 and -1 or 0)
end

local function category_of(text)
    return evaluator.category(value(text))
end

local function names(list)
    local out = {}
    for i, card in ipairs(list) do
        out[i] = cards.format(card)
    end
    return table.concat(out, " ")
end

describe("evaluator", function()
    describe("categories", function()
        it("counts every 5-card hand in the textbook category totals", function()
            local expected = { high_card = 1302540, pair = 1098240, two_pair = 123552, trips = 54912,
                straight = 10200, flush = 5108, full_house = 3744, quads = 624, straight_flush = 40 }
            local counts, h = {}, {}
            for a = 0, 47 do for b = a + 1, 48 do for c = b + 1, 49 do for d = c + 1, 50 do
                for e = d + 1, 51 do
                    h[1], h[2], h[3], h[4], h[5] = a, b, c, d, e
                    local category = evaluator.category(evaluator.evaluate(h))
                    counts[category] = (counts[category] or 0) + 1
                end
            end end end end
            assert.are.same(expected, counts)
        end)

        it("counts every 7-card hand in the textbook category totals", function()
            local expected = { high_card = 23294460, pair = 58627800, two_pair = 31433400, trips = 6461620,
                straight = 6180020, flush = 4047644, full_house = 3473184, quads = 224848,
                straight_flush = 41584 }
            local counts, evaluate7 = {}, evaluator.evaluate7
            for a = 0, 45 do for b = a + 1, 46 do for c = b + 1, 47 do for d = c + 1, 48 do
                for e = d + 1, 49 do for f = e + 1, 50 do for g = f + 1, 51 do
                    local category = evaluator.category(evaluate7(a, b, c, d, e, f, g))
                    counts[category] = (counts[category] or 0) + 1
                end end end
            end end end end
            assert.are.same(expected, counts)
        end)

        it("ranks the nine categories in strictly increasing order", function()
            local ladder = {
                "As Kd 9c 7h 4s", "As Ad 9c 7h 4s", "As Ad 9c 9h 4s", "As Ad Ac 7h 4s", "5s 4d 3c 2h As",
                "As Ks 9s 7s 4s", "As Ad Ac 7h 7s", "As Ad Ac Ah 4s", "9s 8s 7s 6s 5s",
            }
            for i = 2, #ladder do
                assert.is_true(value(ladder[i]) > value(ladder[i - 1]), ladder[i])
            end
        end)

        it("rejects hands outside 5 to 7 cards", function()
            assert.has_error(function() evaluator.evaluate(hand("As Kd 9c 7h")) end)
            assert.has_error(function() evaluator.evaluate(hand("As Kd 9c 7h 4s 3d 2c 5h")) end)
        end)

        it("evaluates 6-card hands like the best 5 of them", function()
            assert.are.equal(value("As Ks 9s 7s 4s"), value("As Ks 9s 7s 4s 2d"))
            assert.are.equal("two_pair", category_of("As Ad 9c 9h 4s 2d"))
        end)
    end)

    describe("straights", function()
        it("treats the ace as low in the wheel, which is the lowest straight", function()
            assert.are.equal("straight", category_of("As 2d 3h 4c 5s Kd Qh"))
            assert.is_true(value("As 2d 3h 4c 5s Kd Qh") < value("2c 3d 4h 5s 6c Kd Qh"))
        end)

        it("lets the wheel beat a pair of aces that shares its ace", function()
            assert.are.equal("straight", category_of("5c 4d 3h 2s Ac Ad Kh"))
        end)

        it("ranks a broadway straight above a king-high straight", function()
            assert.is_true(value("Ts Jd Qh Kc As 2d 3h") > value("9s Td Jh Qc Kd 2d 3h"))
        end)

        it("does not wrap around the ace", function()
            assert.are.equal("high_card", category_of("Qs Kd As 2d 3h 7c 9h"))
        end)

        it("uses the highest straight when seven cards hold several", function()
            assert.are.equal(value("4s 5d 6h 7c 8s Kd Kh"), value("3c 4s 5d 6h 7c 8s Kd"))
        end)
    end)

    describe("flushes and straight flushes", function()
        it("plays the five best suited cards out of six", function()
            assert.are.equal(value("As Ks Qs Js 9s 8d 7d"), value("As Ks Qs Js 9s 2s 3d"))
        end)

        it("breaks flush ties on the lowest of the five cards", function()
            assert.is_true(value("As Ks Qs Js 9s") > value("As Ks Qs Js 8s"))
        end)

        it("finds a straight flush that hides behind a different off-suit straight", function()
            assert.are.equal("straight_flush", category_of("As 2s 3s 4s 5s 6d 7h"))
            assert.are.equal(value("As 2s 3s 4s 5s Kd Qh"), value("As 2s 3s 4s 5s 6d 7h"))
        end)

        it("does not mistake a flush plus an off-suit straight for a straight flush", function()
            assert.are.equal("flush", category_of("2s 3s 4s 5s 9s 6d Ah"))
        end)

        it("ranks a royal flush above a king-high straight flush", function()
            assert.is_true(value("Ts Js Qs Ks As 2d 3h") > value("9s Ts Js Qs Ks 2d 3h"))
        end)
    end)

    describe("kickers and ties", function()
        it("picks the best two pairs and the best kicker among three pairs", function()
            assert.are.equal(value("As Ad Kc Kd Qh Qs 2c"), value("As Ad Kc Kd Qh 3s 2c"))
            assert.is_true(value("As Ad Kc Kd Jh 2s 3c") < value("As Ad Kc Kd Qh 3s 2c"))
        end)

        it("decides pairs on the third kicker", function()
            assert.is_true(value("As Ad Kc Qd Jh 2c 3d") > value("As Ad Kc Qd Th 2c 3d"))
        end)

        it("plays two trips as a full house of the higher over the lower", function()
            assert.are.equal(value("Ac Ad Ah Kc Kd 2s 3s"), value("Ac Ad Ah Kc Kd Kh 2s"))
            assert.is_true(value("Ac Ad Ah Kc Kd Qc Qd") > value("Ac Ad Ah Qc Qd Jc Jd"))
        end)

        it("uses a trips rank as the kicker of quads when it is the best remaining card", function()
            assert.are.equal(value("2c 2d 2h 2s Ac 3d 4h"), value("2c 2d 2h 2s Ac Ad Ah"))
            assert.is_true(value("Ac Ad Ah As Kc Qd Jh") > value("Ac Ad Ah As Qc Jd Th"))
        end)

        it("ties when the board plays for both players", function()
            assert.are.equal(value("Ts Js Qs Ks As 2c 3d"), value("Ts Js Qs Ks As 4c 5d"))
        end)

        it("ignores cards outside the best five", function()
            assert.are.equal(value("Ah Kd Qc Jh 9s 3c 2d"), value("Ah Kd Qc Jh 9s 8c 7d"))
        end)
    end)

    describe("against the reference evaluator", function()
        local function same_ordering(a, b)
            local fast = sign(evaluator.evaluate(a) - evaluator.evaluate(b))
            local slow = sign(reference.evaluate(a) - reference.evaluate(b))
            assert.are.equal(slow, fast, names(a) .. " vs " .. names(b))
        end

        local function deal(generator, count)
            return { unpack(cards.shuffle(cards.deck(), generator), 1, count) }
        end

        it("orders random 7-card hands the same way", function()
            local generator = rng.new(SEED)
            for _ = 1, RANDOM_PAIRS do
                same_ordering(deal(generator, 7), deal(generator, 7))
            end
        end)

        it("orders hands that share a board, where kickers and ties decide", function()
            local generator = rng.new(SEED + 1)
            for _ = 1, SHARED_BOARD_PAIRS do
                local deck = cards.shuffle(cards.deck(), generator)
                local board = { unpack(deck, 1, 5) }
                local a = { deck[6], deck[7], unpack(board) }
                local b = { deck[8], deck[9], unpack(board) }
                same_ordering(a, b)
            end
        end)

        it("agrees with the reference on the category of random hands", function()
            local generator = rng.new(SEED + 2)
            for _ = 1, RANDOM_PAIRS do
                local h = deal(generator, 7)
                assert.are.equal(reference.category(reference.evaluate(h)), evaluator.category(evaluator.evaluate(h)),
                    names(h))
            end
        end)
    end)

    describe("evaluate7", function()
        it("matches evaluate for the same cards", function()
            local generator = rng.new(SEED + 3)
            for _ = 1, RANDOM_PAIRS do
                local h = { unpack(cards.shuffle(cards.deck(), generator), 1, 7) }
                assert.are.equal(evaluator.evaluate(h), evaluator.evaluate7(unpack(h)))
            end
        end)

        it("allocates nothing on the hot path", function()
            collectgarbage("collect")
            collectgarbage("stop")
            local before, evaluate7 = collectgarbage("count"), evaluator.evaluate7
            for i = 1, ALLOCATION_RUNS do
                evaluate7(0, 5, 10, 15, 20, 25, i % 52)
            end
            local grown = collectgarbage("count") - before
            collectgarbage("restart")
            assert.is_true(grown < ALLOCATION_TOLERANCE_KB, "grew by " .. grown .. " KB")
        end)
    end)

    describe("describe", function()
        it("names the pairs of a two pair hand and lists the five cards that play", function()
            local description = evaluator.describe(hand("As Ah 8d 8c Kd 2h 3c"))
            assert.are.equal("two_pair", description.category)
            assert.are.equal("hand.two_pair", description.key)
            assert.are.same({ high = "A", low = "8" }, description.params)
            assert.are.equal("As Ah 8d 8c Kd", names(description.best))
        end)

        it("lists the wheel with the ace last", function()
            local description = evaluator.describe(hand("Ac 2d 3h 4s 5c Kd Qh"))
            assert.are.equal("hand.straight", description.key)
            assert.are.same({ high = "5" }, description.params)
            assert.are.equal("5c 4s 3h 2d Ac", names(description.best))
        end)

        it("names the trips and the pair of a full house, even with two trips", function()
            local description = evaluator.describe(hand("Ac Ad Ah Kc Kd Kh 2s"))
            assert.are.same({ trips = "A", pair = "K" }, description.params)
            assert.are.equal(5, #description.best)
        end)

        it("gives the royal flush its own key", function()
            local description = evaluator.describe(hand("Ts Js Qs Ks As 2d 3h"))
            assert.are.equal("straight_flush", description.category)
            assert.are.equal("hand.royal_flush", description.key)
        end)

        it("renders in Rioplatense Spanish and in English", function()
            local spanish, english = i18n.new("es"), i18n.new("en")
            local two_pair = evaluator.describe(hand("As Ah 8d 8c Kd 2h 3c"))
            assert.are.equal("Doble par, ases y ochos", evaluator.render(two_pair, spanish))
            assert.are.equal("Two pair, aces and eights", evaluator.render(two_pair, english))
            local wheel = evaluator.describe(hand("Ac 2d 3h 4s 5c Kd Qh"))
            assert.are.equal("Escalera hasta el cinco", evaluator.render(wheel, spanish))
            local quads = evaluator.describe(hand("Qc Qd Qh Qs 2c 3d 4h"))
            assert.are.equal("Póker de reinas", evaluator.render(quads, spanish))
        end)
    end)
end)
