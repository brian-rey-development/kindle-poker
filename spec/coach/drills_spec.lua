local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local drills = require("poker/coach/drills")
local i18n = require("poker/i18n/init")
local reference = require("support/reference_evaluator")
local rng = require("poker/core/rng")
local view = require("poker/core/engine/view")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD = action_kinds.FOLD

local SEED = 2026
local SAMPLES = 150
local POSITION_SAMPLES = 1500
local BRUTE_FORCE_DRILLS = 4
local BUCKET_LIMITS = { 0.25, 0.4, 0.55, 0.7 }

local function generate_many(kind, count)
    local generator, out = rng.new(SEED), {}
    for i = 1, count do
        out[i] = assert(drills.generate(kind, generator))
    end
    return out
end

local function round_half_up(value)
    return math.floor(value + 0.5)
end

describe("pot odds drills", function()
    it("ask for bet over the final pot, which is the pot plus the bet plus the call", function()
        for _, drill in ipairs(generate_many("pot_odds", SAMPLES)) do
            local pot, bet = drill.spot.pot, drill.spot.bet
            local expected = round_half_up(100 * bet / (pot + bet + bet))
            assert.are.equal("p" .. expected, drill.answer)
        end
    end)

    it("offer four different percentages that include the answer", function()
        for _, drill in ipairs(generate_many("pot_odds", SAMPLES)) do
            local seen, has_answer = {}, false
            for _, option in ipairs(drill.options) do
                assert.is_nil(seen[option.id])
                seen[option.id] = true
                has_answer = has_answer or option.id == drill.answer
            end
            assert.are.equal(4, #drill.options)
            assert.is_true(has_answer)
            for _, option in ipairs(drill.options) do
                assert.are.equal("p" .. round_half_up(100 * option.params.value.pct), option.id)
            end
        end
    end)

    it("explains the answer with the numbers of the spot", function()
        local drill = {
            kind = "pot_odds", spot = { pot = 300, bet = 100 },
            options = { { id = "p20" }, { id = "p33" } }, answer = "p20",
        }
        local verdict = assert(drills.check(drill, "p33"))
        assert.is_false(verdict.correct)
        local expected = { pot = { chips = 300 }, bet = { chips = 100 }, total = { chips = 500 }, need = { pct = 0.2 } }
        assert.are.same(expected, verdict.explain.params)
        assert.is_true(assert(drills.check(drill, "p20")).correct)
    end)
end)

describe("preflop open drills", function()
    it("name the seat with the label the table shows", function()
        local labels = {}
        for _, drill in ipairs(generate_many("preflop_open", SAMPLES)) do
            local label = view.POSITION_LABELS[drill.spot.position]
            assert.are.equal(label, drill.prompt.params.position)
            assert.are.equal(label, assert(drills.check(drill, drill.answer)).explain.params.position)
            labels[drill.spot.position] = label
        end
        assert.are.equal("HJ", labels.mp)
    end)

    local function count_by_position(drill_list)
        local opens, total = {}, {}
        for _, drill in ipairs(drill_list) do
            local position = drill.spot.position
            total[position] = (total[position] or 0) + 1
            opens[position] = (opens[position] or 0) + (drill.answer == "open" and 1 or 0)
        end
        return opens, total
    end

    it("opens premium hands everywhere and folds the worst ones everywhere", function()
        local premium = { AA = true, KK = true, QQ = true, AKs = true, AKo = true }
        local trash = { ["32o"] = true, ["42o"] = true, ["72o"] = true, ["83o"] = true }
        for _, drill in ipairs(generate_many("preflop_open", POSITION_SAMPLES)) do
            local name = combos.class_name(drill.spot.class)
            local where = name .. " from " .. drill.spot.position
            if premium[name] then
                assert.are.equal("open", drill.answer, where)
            end
            if trash[name] then
                assert.are.equal(FOLD, drill.answer, where)
            end
        end
    end)

    it("opens a wider range the later the position", function()
        local opens, total = count_by_position(generate_many("preflop_open", POSITION_SAMPLES))
        local function rate(position)
            return opens[position] / total[position]
        end
        assert.is_true(rate("utg") < rate("mp") and rate("mp") < rate("co") and rate("co") < rate("btn"))
    end)

    it("explains with the equity of the hand and the share of hands the seat opens", function()
        local drill = generate_many("preflop_open", 1)[1]
        local verdict = assert(drills.check(drill, drill.answer))
        assert.is_true(verdict.correct)
        assert.are.equal(combos.class_name(drill.spot.class), verdict.explain.params.hand)
        assert.is_number(verdict.explain.params.equity.pct)
        assert.is_number(verdict.explain.params.share.pct)
    end)
end)

describe("best hand drills", function()
    local function reference_value(hole, board)
        local hand = { hole[1], hole[2] }
        for _, card in ipairs(board) do
            hand[#hand + 1] = card
        end
        return reference.evaluate(hand)
    end

    it("name the hand a second evaluator ranks higher", function()
        for _, drill in ipairs(generate_many("best_hand", SAMPLES)) do
            local a = reference_value(drill.spot.a, drill.spot.board)
            local b = reference_value(drill.spot.b, drill.spot.board)
            assert.are_not.equal(a, b)
            assert.are.equal(a > b and "a" or "b", drill.answer)
        end
    end)

    it("deal each card once", function()
        for _, drill in ipairs(generate_many("best_hand", SAMPLES)) do
            local seen, spot = {}, drill.spot
            for _, group in ipairs({ spot.board, spot.a, spot.b }) do
                for _, card in ipairs(group) do
                    assert.is_nil(seen[card])
                    seen[card] = true
                end
            end
        end
    end)

    it("translate the hand names when given a translator", function()
        local drill = generate_many("best_hand", 1)[1]
        local verdict = assert(drills.check(drill, drill.answer, i18n.new("es")))
        assert.is_nil(verdict.explain.params.winnerHand:find("hand%."))
        assert.is_nil(verdict.explain.params.loserHand:find("{", 1, true))
    end)
end)

describe("equity guess drills", function()
    local function brute_force_river_equity(hole, board)
        local known = {}
        for _, card in ipairs({ unpack(hole) }) do known[card] = true end
        for _, card in ipairs(board) do known[card] = true end
        local live = {}
        for card = 0, 51 do
            if not known[card] then live[#live + 1] = card end
        end
        local mine = { hole[1], hole[2], unpack(board) }
        local mine_value = reference.evaluate(mine)
        local points, deals = 0, 0
        for i = 1, #live - 1 do
            for j = i + 1, #live do
                local theirs = reference.evaluate({ live[i], live[j], unpack(board) })
                deals = deals + 1
                points = points + (mine_value > theirs and 1 or mine_value == theirs and 0.5 or 0)
            end
        end
        return points / deals
    end

    local function bucket(value)
        local index = 1
        for _, limit in ipairs(BUCKET_LIMITS) do
            if value >= limit then index = index + 1 end
        end
        return "b" .. index
    end

    it("hold the exact equity against a random hand and the bucket it falls in", function()
        local checked, generator = 0, rng.new(SEED)
        while checked < BRUTE_FORCE_DRILLS do
            local drill = assert(drills.generate("equity_guess", generator))
            if #drill.spot.board == 5 then
                local exact = brute_force_river_equity(drill.spot.hole, drill.spot.board)
                assert.is_true(math.abs(exact - drill.spot.equity) < 1e-12)
                assert.are.equal(bucket(exact), drill.answer)
                checked = checked + 1
            end
        end
    end)

    it("offer five ordered buckets and score a wrong pick without a crash", function()
        local drill = generate_many("equity_guess", 1)[1]
        assert.are.equal(5, #drill.options)
        local wrong = drill.answer == "b1" and "b2" or "b1"
        assert.is_false(assert(drills.check(drill, wrong)).correct)
    end)
end)

describe("drills", function()
    it("list every kind in order and generate each one", function()
        assert.are.same({ "pot_odds", "preflop_open", "best_hand", "equity_guess" }, drills.KINDS)
        for _, kind in ipairs(drills.KINDS) do
            assert.are.equal(kind, assert(drills.generate(kind, rng.new(SEED))).kind)
        end
    end)

    it("generate the same drill from the same seed", function()
        for _, kind in ipairs(drills.KINDS) do
            local first = assert(drills.generate(kind, rng.new(SEED)))
            local second = assert(drills.generate(kind, rng.new(SEED)))
            assert.are.equal(first.answer, second.answer)
            assert.are.same(first.prompt, second.prompt)
        end
    end)

    it("reject unknown kinds and unknown options", function()
        local _, kind_err = drills.generate("tarot", rng.new(SEED))
        assert.are.equal("unknown_drill", kind_err.code)
        local drill = generate_many("pot_odds", 1)[1]
        local _, option_err = drills.check(drill, "nope")
        assert.are.equal("unknown_option", option_err.code)
    end)

    it("shows cards in their usual notation", function()
        local drill = generate_many("equity_guess", 1)[1]
        for token in drill.prompt.params.hand:gmatch("%S+") do
            assert.is_number(cards.parse(token))
        end
    end)
end)
