local cards = require("poker/core/cards")
local combo_index = require("support/combo_index")
local combos = require("poker/core/combos")
local equity = require("poker/core/equity")
local preflop = require("poker/ai/data/preflop_equity")
local reference = require("support/reference_evaluator")
local rng = require("poker/core/rng")

local SEED = 20261209
local MONTE_CARLO_SAMPLES = 40000
local STDERRS = 4
local MIN_TOLERANCE = 0.006

local function hand(text)
    return assert(cards.parse_list(text))
end

local function fake_clock(step)
    local clock = { time = 0, calls = 0 }
    function clock.now_ms()
        local now = clock.time
        clock.time = clock.time + step
        clock.calls = clock.calls + 1
        return now
    end
    return clock
end

local function single(text)
    local c1, c2 = unpack(hand(text))
    return { [combo_index.of(c1, c2)] = 1 }
end

local function estimate(spec)
    local result, err = equity.estimate({
        hero = hand(spec.hero), board = hand(spec.board or ""), opponents = spec.opponents,
        dead = spec.dead, budget_ms = spec.budget_ms or 1000,
        rng = rng.new(SEED), clock = spec.clock or fake_clock(1), exact = spec.exact,
        max_samples = spec.max_samples,
    })
    return assert(result, err and err.code)
end

local function simulate(hero, opponent_classes)
    return estimate({
        hero = hero, opponents = { assert(combos.range(opponent_classes)) },
        budget_ms = math.huge, max_samples = MONTE_CARLO_SAMPLES,
    })
end

local function assert_close(expected, result)
    local tolerance = math.max(STDERRS * result.stderr, MIN_TOLERANCE)
    assert.is_true(math.abs(result.equity - expected) <= tolerance,
        string.format("expected %.4f, got %.4f (stderr %.4f)", expected, result.equity, result.stderr))
end

local function brute_force_river(hero_text, board_text, dead)
    local hero, board = hand(hero_text), hand(board_text)
    local known = {}
    for _, list in ipairs({ hero, board, dead or {} }) do
        for _, card in ipairs(list) do known[card] = true end
    end
    local live = {}
    for card = 0, 51 do
        if not known[card] then live[#live + 1] = card end
    end
    local hero_value = reference.evaluate({ hero[1], hero[2], unpack(board) })
    local share, deals = 0, 0
    for i = 1, #live - 1 do
        for j = i + 1, #live do
            local villain = reference.evaluate({ live[i], live[j], unpack(board) })
            share = share + (hero_value > villain and 1 or (hero_value == villain and 0.5 or 0))
            deals = deals + 1
        end
    end
    return share / deals
end

describe("equity", function()
    describe("exact results", function()
        it("splits the pot when the board plays for both players", function()
            local result = estimate({ hero = "2c 3d", board = "Ts Js Qs Ks As", opponents = { single("4c 5d") } })
            assert.are.equal(0.5, result.equity)
            assert.are.equal(1, result.tie)
            assert.are.equal(0, result.win)
            assert.is_true(result.exact)
        end)

        it("finds a turn equity that can be counted by hand", function()
            local result = estimate({ hero = "Ac Ad", board = "2c 7d 9h 3s", opponents = { single("Ks Kh") } })
            assert.is_true(result.exact)
            assert.are.equal(44, result.samples)
            assert.is_true(math.abs(result.equity - 42 / 44) < 1e-12)
        end)

        it("matches a brute-force count over every opponent hand on the river", function()
            local spots = {
                { "Ah Qd", "Ks Jd Tc 2h 7s" },
                { "9c 9d", "9h 9s 4c 4d Kh" },
                { "7c 2d", "Ts Js Qs Ks As" },
            }
            for _, spot in ipairs(spots) do
                local result = estimate({ hero = spot[1], board = spot[2], opponents = { "random" } })
                assert.is_true(result.exact)
                assert.is_true(math.abs(result.equity - brute_force_river(spot[1], spot[2])) < 1e-12, spot[1])
            end
        end)

        it("removes dead cards from the opponent's possible hands", function()
            local hero, board, kept = "As Ks", "Kh Qs Js 2h 9d", hand("3c 4c")
            local excluded = {}
            for _, card in ipairs(hand(hero .. " " .. board)) do excluded[card] = true end
            for _, card in ipairs(kept) do excluded[card] = true end
            local dead = {}
            for card = 0, 51 do
                if not excluded[card] then dead[#dead + 1] = card end
            end
            local result = estimate({ hero = hero, board = board, dead = dead, opponents = { "random" } })
            assert.is_true(result.exact)
            assert.are.equal(1, result.samples)
            assert.are.equal(brute_force_river(hero, board, dead), result.equity)
        end)

        it("weights opponent hands inside a range", function()
            local board = "Kc 7d 2h 9s 3c"
            local strong, weak = single("Ks Kd"), single("Tc Td")
            local mixed = { [next(strong)] = 3, [next(weak)] = 1 }
            local hero = "Ac Ad"
            local vs_strong = estimate({ hero = hero, board = board, opponents = { strong } }).equity
            local vs_weak = estimate({ hero = hero, board = board, opponents = { weak } }).equity
            local result = estimate({ hero = hero, board = board, opponents = { mixed } })
            assert.is_true(math.abs(result.equity - (3 * vs_strong + vs_weak) / 4) < 1e-12)
        end)

        it("is exact on the river even when the clock never advances", function()
            local result = estimate({ hero = "Ah Qd", board = "Ks Jd Tc 2h 7s", opponents = { "random" },
                clock = fake_clock(0) })
            assert.is_true(result.exact)
        end)
    end)

    describe("Monte Carlo", function()
        it("puts aces against kings near 82 percent", function()
            assert_close(0.82, simulate("As Ah", { "KK" }))
        end)

        it("puts ace-king suited against queens near 46 percent", function()
            assert_close(0.46, simulate("As Ks", { "QQ" }))
        end)

        it("splits the deal over several random opponents", function()
            local result = estimate({ hero = "As Ah", opponents = { "random", "random", "random" },
                budget_ms = math.huge, max_samples = MONTE_CARLO_SAMPLES })
            assert_close(0.64, result)
            assert.is_false(result.exact)
        end)

        it("is reproducible for the same seed", function()
            local spec = { hero = "Jh Td", board = "2c 7d 9h", opponents = { "random" }, budget_ms = math.huge,
                max_samples = 1000, exact = false }
            assert.are.equal(estimate(spec).equity, estimate(spec).equity)
        end)

        it("reports win and tie so that equity equals win plus half the ties against one opponent", function()
            local result = estimate({ hero = "Ah Kd", board = "Ac Kc 2d", opponents = { "random" },
                budget_ms = math.huge, max_samples = 5000, exact = false })
            assert.is_true(math.abs(result.equity - (result.win + result.tie / 2)) < 1e-9)
        end)

        it("fails cleanly when the opponents' ranges cannot be dealt together", function()
            local ace_king = single("As Ks")
            local result, err = equity.estimate({ hero = hand("2c 3d"), board = {}, opponents = { ace_king, ace_king },
                budget_ms = 10, rng = rng.new(SEED), clock = fake_clock(1) })
            assert.is_nil(result)
            assert.are.equal("unsatisfiable_ranges", err.code)
        end)
    end)

    describe("time budget", function()
        local TURN = { hero = "Ac Ad", board = "2c 7d 9h 3s", opponents = { "random" } }

        it("stops when the injected clock reaches the budget", function()
            local clock = fake_clock(1)
            local result = estimate({ hero = "As Ks", opponents = { "random" }, budget_ms = 20, clock = clock })
            assert.is_true(result.samples > 0)
            assert.is_true(clock.time <= 21, "clock advanced to " .. clock.time)
        end)

        it("takes more samples when given more time", function()
            local short = estimate({ hero = "As Ks", opponents = { "random" }, budget_ms = 5 })
            local long = estimate({ hero = "As Ks", opponents = { "random" }, budget_ms = 50 })
            assert.is_true(long.samples > short.samples)
        end)

        it("enumerates a turn when the measured speed says it fits", function()
            local result = estimate({ hero = TURN.hero, board = TURN.board, opponents = TURN.opponents,
                budget_ms = 100000 })
            assert.is_true(result.exact)
        end)

        it("falls back to sampling a turn when the budget is too small to enumerate it", function()
            local result = estimate({ hero = TURN.hero, board = TURN.board, opponents = TURN.opponents,
                budget_ms = 3 })
            assert.is_false(result.exact)
            assert.is_true(math.abs(result.equity - 0.8815) < 0.03)
        end)

        it("always takes at least one batch of samples, even with no budget", function()
            local result = estimate({ hero = "As Ks", opponents = { "random" }, budget_ms = 0 })
            assert.is_true(result.samples > 0)
        end)
    end)

    describe("input validation", function()
        local function call(overrides)
            local spec = { hero = hand("As Ks"), board = {}, opponents = { "random" }, budget_ms = 10,
                rng = rng.new(SEED), clock = fake_clock(1) }
            for key, value in pairs(overrides) do spec[key] = value end
            return equity.estimate(spec)
        end

        it("raises on a card that appears twice", function()
            assert.has_error(function() call({ board = hand("As 2d 3c") }) end)
        end)

        it("raises on a board with one or two cards", function()
            assert.has_error(function() call({ board = hand("2d 3c") }) end)
        end)

        it("reports an opponent range with no playable hand", function()
            local result, err = call({ opponents = { single("As Kd"), single("Ah Ks") }, hero = hand("Ac Kd") })
            assert.is_nil(result)
            assert.are.equal("empty_range", err.code)
        end)
    end)

    describe("preflop table", function()
        local ROWS_PER_OPPONENT_COUNT = 5

        it("holds known heads-up equities against a random hand", function()
            assert.is_true(math.abs(preflop[combos.parse_class("AA")][1] - 0.852) < 0.004)
            assert.is_true(math.abs(preflop[combos.parse_class("72o")][1] - 0.346) < 0.005)
            assert.is_true(math.abs(preflop[combos.parse_class("AKs")][1] - 0.670) < 0.005)
        end)

        it("falls as opponents are added", function()
            for class = 1, combos.CLASS_COUNT do
                for opponents = 2, ROWS_PER_OPPONENT_COUNT do
                    assert.is_true(preflop[class][opponents] < preflop[class][opponents - 1], combos.class_name(class))
                end
            end
        end)

        it("averages to a fair share over all 1326 hands", function()
            for opponents = 1, ROWS_PER_OPPONENT_COUNT do
                local total = 0
                for class = 1, combos.CLASS_COUNT do
                    total = total + preflop[class][opponents] * #combos.class_combos(class)
                end
                assert.is_true(math.abs(total / combos.COUNT - 1 / (opponents + 1)) < 0.003, opponents)
            end
        end)
    end)
end)
