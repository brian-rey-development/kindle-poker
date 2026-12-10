local env = require("support/coach_env")
local fixture = require("fixtures/hand_headsup")
local freeze = require("support/freeze")
local harness = require("core/engine/harness")
local combo_index = require("support/combo_index")
local rng = require("poker/core/rng")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local HERO, VILLAIN = 1, 2
local BUDGET_MS = 40
local HERO_STACK = 5000
local EPSILON = 1e-9

local hand, single = combo_index.hand, combo_index.single

local function combo(text)
    local c1, c2 = unpack(hand(text))
    return combo_index.of(c1, c2)
end

local function weighted(entries)
    local range = {}
    for text, weight in pairs(entries) do
        range[combo(text)] = weight
    end
    return range
end

local function facing_bet(spec)
    return {
        seat = HERO, hole = hand(spec.hole), board = hand(spec.board), street = "river", button = 1,
        blinds = { small = 25, big = 50, ante = 0 }, pot = spec.pot, to_call = spec.to_call,
        legal = { [FOLD] = true, [CHECK] = false, [CALL] = spec.to_call,
            [RAISE] = { min = 2 * spec.to_call, max = HERO_STACK }, [ALL_IN] = HERO_STACK },
        seats = {
            { seat = HERO, stack = HERO_STACK, committed = 0, status = "active", position = "btn" },
            { seat = VILLAIN, stack = HERO_STACK, committed = spec.to_call, status = "active",
                position = "bb", profile_id = "tag" },
        },
        active_opponents = 1, history = {},
    }
end

local function free_check(spec)
    local view = facing_bet({ hole = spec.hole, board = spec.board, pot = spec.pot, to_call = 0 })
    view.legal = { [FOLD] = true, [CHECK] = true, [BET] = { min = 50, max = HERO_STACK }, [ALL_IN] = HERO_STACK }
    view.seats[VILLAIN].committed = 0
    return view
end

local function analyze_against(range, fold_to_pressure)
    return env.load_analyze({
        ranges = env.fixed_ranges({ [VILLAIN] = range }),
        profiles = env.profiles_with(fold_to_pressure or 0),
    })
end

local function advise(analyze, view)
    return assert(analyze.advise(view, rng.new(1), env.fake_clock(1), BUDGET_MS))
end

local NUTS = { hole = "Ah Kh", board = "Qh Jh Th 2c 3d" }
local HOPELESS = { hole = "7d 2d", board = "Ks Kd 8c 8h 3s" }
local BEATS_HOPELESS = weighted({ ["Ac Qc"] = 49, ["4c 5c"] = 1 })

describe("coach math on a river spot with a known opponent range", function()
    it("prices the call with exact pot odds and the equity-weighted pot", function()
        local analyze = analyze_against(single("9c 9d"))
        local advice = advise(analyze, facing_bet({ hole = NUTS.hole, board = NUTS.board, pot = 300, to_call = 100 }))
        assert.are.equal(1, advice.equity)
        assert.are.equal(100 / 400, advice.pot_odds)
        assert.are.equal(1 * (300 + 100) - 100, advice.ev.call)
        assert.are.equal(0, advice.ev.fold)
    end)

    it("never advises folding the nuts", function()
        local analyze = analyze_against(single("9c 9d"))
        local advice = advise(analyze, facing_bet({ hole = NUTS.hole, board = NUTS.board, pot = 300, to_call = 100 }))
        assert.are_not.equal(FOLD, advice.recommended.type)
    end)

    it("advises folding to a huge bet with 2% equity and shows the numbers behind it", function()
        local analyze = analyze_against(BEATS_HOPELESS)
        local view = facing_bet({ hole = HOPELESS.hole, board = HOPELESS.board, pot = 2000, to_call = 1000 })
        local advice = advise(analyze, view)
        assert.is_true(math.abs(advice.equity - 0.02) < EPSILON)
        assert.are.equal(1000 / 3000, advice.pot_odds)
        assert.is_true(math.abs(advice.ev.call - (0.02 * 3000 - 1000)) < 1e-6)
        assert.are.equal(FOLD, advice.recommended.type)
        assert.is_true(math.abs(advice.explain.params.equity.pct - 0.02) < EPSILON)
        assert.are.equal(1000 / 3000, advice.explain.params.need.pct)
    end)

    it("never recommends folding when checking is free", function()
        local analyze = analyze_against(BEATS_HOPELESS)
        local advice = advise(analyze, free_check({ hole = HOPELESS.hole, board = HOPELESS.board, pot = 200 }))
        assert.are.equal(CHECK, advice.recommended.type)
    end)

    it("loses exactly the bet when a raise folds out nothing and always loses", function()
        local analyze = analyze_against(single("Ac Qc"), 0)
        local advice = advise(analyze, free_check({ hole = HOPELESS.hole, board = HOPELESS.board, pot = 100 }))
        assert.are.equal(-67, advice.ev.raise)
    end)

    it("values a bluff more as the opponent folds more", function()
        local spot = { hole = HOPELESS.hole, board = HOPELESS.board, pot = 100 }
        local stubborn = advise(analyze_against(single("Ac Qc"), 0.1), free_check(spot))
        local timid = advise(analyze_against(single("Ac Qc"), 0.8), free_check(spot))
        assert.is_true(timid.ev.raise > stubborn.ev.raise)
    end)

    it("expects fewer folds from a stronger range", function()
        local spot = { hole = HOPELESS.hole, board = HOPELESS.board, pot = 100 }
        local against_strong = advise(analyze_against(single("Ac Qc"), 0.8), free_check(spot))
        local against_weak = advise(analyze_against(single("4c 5c"), 0.8), free_check(spot))
        assert.is_true(against_strong.explain.params.foldPct.pct < against_weak.explain.params.foldPct.pct)
    end)

    it("does not bluff-raise into a range that beats it, even against a player who folds a lot", function()
        local analyze = analyze_against(BEATS_HOPELESS, 0.75)
        local view = facing_bet({ hole = HOPELESS.hole, board = HOPELESS.board, pot = 1100, to_call = 1000 })
        assert.are.equal(FOLD, advise(analyze, view).recommended.type)
    end)

    it("prices a short all-in call against the part of the pot the hero can win", function()
        local view = facing_bet({ hole = NUTS.hole, board = NUTS.board, pot = 1000, to_call = 600 })
        view.to_call = 400
        view.legal = { [FOLD] = true, [CHECK] = false, [CALL] = 400, [ALL_IN] = 400 }
        view.seats[HERO].stack = 400
        local advice = advise(analyze_against(single("9c 9d")), view)
        assert.are.equal(400 / (800 + 400), advice.pot_odds)
        assert.are.equal(800, advice.ev.call)
    end)
end)

local function river_record(hero_cards, board, river_steps)
    local st = harness.hand({
        stacks = { [HERO] = 10000, [VILLAIN] = 10000 }, holes = { [HERO] = hero_cards, [VILLAIN] = "Ac Qc" },
        board = board, button = HERO, config = { seats = 2, small_blind = 25, big_blind = 50 },
    })
    local steps = { "1 call", "2 check", "2 check", "1 check", "2 check", "1 check" }
    for _, step in ipairs(river_steps) do
        steps[#steps + 1] = step
    end
    local final = harness.play(st, steps)
    return {
        version = 1, hand_number = 1, mode = "cash", events = final.log,
        roster = { { seat = HERO, name = "Vos" }, { seat = VILLAIN, name = "Bot", profile_id = "tag" } },
    }
end

local function review_river(analyze, record)
    local reviews = assert(analyze.review(record, HERO, rng.new(3), env.fake_clock(1), BUDGET_MS))
    return reviews[#reviews]
end

describe("coach review verdicts", function()
    it("calls folding the nuts a mistake", function()
        local analyze = analyze_against(single("9c 9d"))
        local record = river_record("Ah Kh", "Qh Jh Th 2c 3d", { "2 bet 100", "1 fold" })
        local review = review_river(analyze, record)
        assert.are.equal("mistake", review.verdict)
        assert.are.equal("river", review.street)
        assert.are.equal("coach.review.fold_bad_call", review.explain.key)
        assert.are.equal(1, review.equity)
    end)

    it("calls paying a huge bet with 2% equity a mistake and the fold a good decision", function()
        for _, fold_to_pressure in ipairs({ 0, 0.75 }) do
            local analyze = analyze_against(BEATS_HOPELESS, fold_to_pressure)
            local paid = river_record("7d 2d", "Ks Kd 8c 8h 3s", { "2 bet 1000", "1 call" })
            local folded = river_record("7d 2d", "Ks Kd 8c 8h 3s", { "2 bet 1000", "1 fold" })
            assert.are.equal("mistake", review_river(analyze, paid).verdict)
            assert.are.equal("good", review_river(analyze, folded).verdict)
        end
    end)

    it("never calls a passive line with the nuts a mistake, because a raise is only an estimate", function()
        local analyze = analyze_against(single("9c 9d"), 0.5)
        local record = river_record("Ah Kh", "Qh Jh Th 2c 3d", { "2 bet 100", "1 call" })
        assert.are_not.equal("mistake", review_river(analyze, record).verdict)
    end)

    it("shows the analysis only what the hero could see", function()
        local seen = {}
        local analyze = env.load_analyze({
            ranges = env.fixed_ranges({ [VILLAIN] = single("9c 9d") }, seen),
            profiles = env.profiles_with(0.5),
        })
        review_river(analyze, river_record("Ah Kh", "Qh Jh Th 2c 3d", { "2 bet 100", "1 fold" }))
        assert.is_true(#seen > 0)
        for _, view in ipairs(seen) do
            for _, event in ipairs(view.history) do
                assert.is_false(event.type == "hole_dealt" and event.seat == VILLAIN)
            end
        end
    end)
end)

describe("coach review of the fixture hand", function()
    local analyze = env.load_analyze()

    it("reviews each decision of the hero in order without touching the record", function()
        local record = fixture.hand_record
        local reviews = freeze.assert_unchanged(record, function()
            return assert(analyze.review(record, HERO, rng.new(5), env.fake_clock(1), BUDGET_MS))
        end)
        assert.are.equal(2, #reviews)
        assert.are.equal("preflop", reviews[1].street)
        assert.are.same({ type = RAISE, amount = 150 }, reviews[1].chosen)
        assert.are.equal("flop", reviews[2].street)
        assert.are.same({ type = BET, amount = 200 }, reviews[2].chosen)
        for _, review in ipairs(reviews) do
            assert.is_true(review.equity > 0 and review.equity < 1)
            assert.are.equal(0, review.ev.fold)
            assert.is_number(review.ev.call)
            assert.is_truthy(review.explain.key:find("^coach%.review%."))
        end
    end)
end)

describe("coach review budget", function()
    local analyze = env.load_analyze()
    local SLACK = 1.5

    it("shares one budget between the decisions of a hand", function()
        local clock = env.fake_clock(1)
        local reviews = assert(analyze.review(fixture.hand_record, HERO, rng.new(5), clock, BUDGET_MS))
        assert.are.equal(2, #reviews)
        assert.is_true(clock.time <= BUDGET_MS * SLACK)
    end)
end)

local function three_way_check(range_b)
    local view = free_check({ hole = NUTS.hole, board = NUTS.board, pot = 300 })
    view.seats[VILLAIN].profile_id = "stubborn"
    view.seats[3] = { seat = 3, stack = HERO_STACK, committed = 0, status = "active", position = "sb",
        profile_id = "timid" }
    view.active_opponents = 2
    return view, env.load_analyze({
        ranges = env.fixed_ranges({ [VILLAIN] = single("9c 9d"), [3] = range_b }),
        profiles = { get = function(id) return { id = id, fold_to_pressure = id == "timid" and 1 or 0 } end },
    })
end

describe("coach raise value in a multiway pot", function()
    it("counts only the chips of an opponent in proportion to how often he stays in", function()
        local view, analyze = three_way_check(single("4c 5c"))
        local advice = advise(analyze, view)
        local total = advice.recommended.amount
        local MAX_FOLD = 0.9
        local expected = 300 + total + (1 - MAX_FOLD) * total
        assert.is_true(math.abs(advice.ev.raise - expected) < EPSILON)
        assert.is_true(advice.ev.raise < 300 + 2 * total)
    end)
end)
