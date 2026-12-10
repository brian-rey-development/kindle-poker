local combo_index = require("support/combo_index")
local combos = require("poker/core/combos")
local harness = require("core/engine/harness")
local random_play = require("support/random_play")
local ranges = require("poker/ai/ranges")
local rng = require("poker/core/rng")
local strength = require("poker/ai/strength")
local state = require("poker/core/engine/state")
local view = require("poker/core/engine/view")
local action_kinds = require("poker/core/engine/action_kinds")
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local RANDOM_HANDS = 400
local STACK = 1000
local ROSTER = {
    { seat = 1, name = "Hero" },
    { seat = 2, name = "Two", profile_id = "tag" },
    { seat = 3, name = "Three", profile_id = "tag" },
}

local function C(text)
    return harness.C(text)
end

local function combo(text)
    return combo_index.of(C(text:sub(1, 2)), C(text:sub(3, 4)))
end

local function total(range)
    local sum = 0
    for _, weight in pairs(range) do
        sum = sum + weight
    end
    return sum
end

local function in_hand(entry)
    return entry.status == "active" or entry.status == ALL_IN
end

local function assert_clean(seat_view, range)
    local dead = {}
    for _, card in ipairs(seat_view.hole) do
        dead[card] = true
    end
    for _, card in ipairs(seat_view.board) do
        dead[card] = true
    end
    local bad = 0
    for index, weight in pairs(range) do
        local c1, c2 = combos.cards(index)
        if dead[c1] or dead[c2] or weight <= 0 or weight > 1 then
            bad = bad + 1
        end
    end
    assert.are.equal(0, bad, "combos with a dead card or a weight outside (0, 1]")
    assert.is_true(total(range) > 0)
end

local function table_of(button)
    local st = harness.hand({
        stacks = { [1] = STACK, [2] = STACK, [3] = STACK },
        holes = { [1] = "Qs Jd", [2] = "7c 2d", [3] = "6h 6d" },
        board = "9c 5d 2s Kh 3c",
        button = button,
    })
    return st
end

local function range_of(st, seat)
    return ranges.estimate(view.for_seat(st, 1, ROSTER), seat)
end

describe("ranges.estimate", function()
    it("never holds a dead card and always keeps some weight, on random hands at every street", function()
        local generator = rng.new(4242)
        for hand = 1, RANDOM_HANDS do
            local scenario = random_play.scenario(generator)
            local st = state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, hand)
            random_play.play_hand(st, generator, function(current)
                local seat_view = view.for_seat(current, current.to_act, ROSTER)
                for _, entry in ipairs(seat_view.seats) do
                    if entry.seat ~= seat_view.seat and in_hand(entry) then
                        assert_clean(seat_view, ranges.estimate(seat_view, entry.seat))
                    end
                end
            end)
        end
    end)

    it("narrows a seat's range once it raises before the flop", function()
        local st = table_of(3)
        local before = range_of(st, 3)
        local after = range_of(harness.act(st, 3, { type = RAISE, amount = 30 }), 3)
        assert.is_true(total(after) < total(before) * 0.65)
        local premium, trash = combo("AhAd"), combo("8s3h")
        assert.is_true(after[premium] / after[trash] > before[premium] / before[trash])
    end)

    it("narrows a seat's range toward strong hands and draws once it bets the flop", function()
        local flop = harness.play(table_of(3), { "3 call", "1 call", "2 check", "1 check", "2 check" })
        local checked = range_of(flop, 3)
        local bet = range_of(harness.act(flop, 3, { type = BET, amount = 30 }), 3)
        assert.is_true(total(bet) < total(checked) * 0.75)
        local set, air = combo("9h9s"), combo("Th8d")
        assert.is_true(bet[set] / bet[air] > checked[set] / checked[air])
    end)

    it("does not let callers change the shared preflop prior", function()
        local st = table_of(3)
        local first = range_of(st, 3)
        for index in pairs(first) do
            first[index] = 0
        end
        assert.is_true(total(range_of(st, 3)) > 0)
    end)

    it("falls back to a generic profile for seats without one, such as the human", function()
        local st = table_of(3)
        local human = ranges.estimate(view.for_seat(st, 3, ROSTER), 1)
        assert.is_true(total(human) > 0)
        assert.is_nil(human[combo("6h6d")])
    end)

    it("hands back a private copy each time, equal to the memoised range", function()
        local st = harness.play(table_of(3), { "3 call", "1 call", "2 check", "1 check", "2 check" })
        local seat_view = view.for_seat(st, 3, ROSTER)
        local first, second = ranges.estimate(seat_view, 1), ranges.estimate(seat_view, 1)
        assert.are_not.equal(first, second)
        assert.are.same(first, second)
    end)

    it("builds a range for each profile a seat is read as, even within one hand", function()
        local st = harness.play(table_of(3), { "3 raise 30" })
        local sums = {}
        for _, id in ipairs({ "nit", "maniac" }) do
            local roster = { { seat = 1 }, { seat = 2 }, { seat = 3, profile_id = id } }
            sums[id] = total(ranges.estimate(view.for_seat(st, 1, roster), 3))
        end
        assert.is_true(sums.nit < sums.maniac)
    end)

    it("keeps the earlier narrowing and skips a street's analysis once its time is up", function()
        local st = harness.hand({
            stacks = { [1] = STACK, [2] = STACK, [3] = STACK },
            holes = { [1] = "Qs Jd", [2] = "7c 2d", [3] = "6h 6d" },
            board = "Ad 7h 3c Js 8s",
            button = 3,
        })
        local flop = harness.play(st, { "3 call", "1 call", "2 check", "1 check", "2 check", "3 bet 30" })
        local expired = { clock = { now_ms = function() return 100 end }, deadline_ms = 0 }
        for _, board in ipairs({ "2c 3d 4h", "5c 6d 7h", "8c 9d Th", "Jc Qd Kh" }) do
            strength.for_board({ harness.C(board:sub(1, 2)), harness.C(board:sub(4, 5)), harness.C(board:sub(7, 8)) })
        end
        local rushed = ranges.estimate(view.for_seat(flop, 1, ROSTER), 3, nil, expired)
        local full = ranges.estimate(view.for_seat(flop, 1, ROSTER), 3)
        assert.is_true(total(rushed) > total(full))
        assert.is_true(total(rushed) > 0)
    end)
end)
