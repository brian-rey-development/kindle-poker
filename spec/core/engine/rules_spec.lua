local harness = require("core/engine/harness")
local action_kinds = require("poker/core/engine/action_kinds")
local actions = require("poker/core/engine/actions")
local reducer = require("poker/core/engine/reducer")
local freeze = require("support/freeze")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local BOARD = "2c 7d 9h 3s 4c"

local function types(events)
    local out = {}
    for _, event in ipairs(events) do
        out[#out + 1] = event.type
    end
    return out
end

local function field(events, name)
    local out = {}
    for _, event in ipairs(events) do
        out[#out + 1] = event[name]
    end
    return out
end

local function hand(stacks, holes, extra)
    local spec = { stacks = stacks, holes = holes, board = BOARD }
    for k, v in pairs(extra or {}) do
        spec[k] = v
    end
    return harness.hand(spec)
end

describe("seating and blinds", function()
    it("makes the heads-up button post the small blind, act first preflop and last afterwards", function()
        local st, events = hand({ [1] = 1000, [2] = 1000 }, { [1] = "As Ad", [2] = "Kc Kd" }, { button = 1 })
        local blinds = harness.of_type(events, "blind_posted")
        assert.are.same({ seat = 1, amount = 5, kind = "small", type = "blind_posted" }, blinds[1])
        assert.are.same({ seat = 2, amount = 10, kind = "big", type = "blind_posted" }, blinds[2])
        assert.are.equal(1, st.to_act)
        st = harness.play(st, { "1 call" })
        assert.are.equal(2, st.to_act)
        assert.is_true(actions.legal(st)[CHECK])
        st = harness.play(st, { "2 check" })
        assert.are.equal("flop", st.street)
        assert.are.equal(2, st.to_act)
        st = harness.play(st, { "2 check" })
        assert.are.equal(1, st.to_act)
    end)

    it("puts the blinds left of the button and skips empty seats", function()
        local st = hand({ [2] = 1000, [4] = 1000, [6] = 1000 },
            { [2] = "As Ad", [4] = "Kc Kd", [6] = "Qc Qd" }, { button = 6 })
        assert.are.equal(5, st.players[2].committed)
        assert.are.equal(10, st.players[4].committed)
        assert.are.equal(6, st.to_act)
        assert.are.equal("out", st.players[1].status)
    end)

    it("gives the big blind the option to raise after limpers", function()
        local st = hand({ [1] = 1000, [2] = 1000, [3] = 1000 },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd" }, { button = 1 })
        st = harness.play(st, { "1 call", "2 call" })
        local legal = actions.legal(st)
        assert.are.equal(3, st.to_act)
        assert.is_true(legal[CHECK])
        assert.are.same({ min = 20, max = 1000 }, legal[RAISE])
    end)

    it("collects antes as dead money that does not count toward the street bet", function()
        local st, events = hand({ [1] = 1000, [2] = 1000, [3] = 1000 },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd" }, { button = 1, config = { ante = 2 } })
        local kinds = field(harness.of_type(events, "blind_posted"), "kind")
        assert.are.same({ "ante", "ante", "ante", "small", "big" }, kinds)
        assert.are.equal(7, st.players[2].total_committed)
        assert.are.equal(5, st.players[2].committed)
        assert.are.same({ { amount = 6, eligible = { 1, 2, 3 } } }, st.pots)
        assert.are.equal(10, actions.legal(st)[CALL])
    end)
end)

describe("raise sizes", function()
    it("makes the minimum raise the size of the last full raise", function()
        local st = hand({ [1] = 1000, [2] = 1000, [3] = 1000 },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd" }, { button = 1 })
        assert.are.same({ min = 20, max = 1000 }, actions.legal(st)[RAISE])
        st = harness.play(st, { "1 raise 30" })
        assert.are.same({ min = 50, max = 1000 }, actions.legal(st)[RAISE])
        st = harness.play(st, { "2 raise 100" })
        assert.are.same({ min = 170, max = 1000 }, actions.legal(st)[RAISE])
    end)

    it("restarts the minimum bet at the big blind on each street", function()
        local st = hand({ [1] = 1000, [2] = 1000 }, { [1] = "As Ad", [2] = "Kc Kd" })
        st = harness.play(st, { "1 raise 100", "2 call" })
        assert.are.same({ min = 10, max = 900 }, actions.legal(st)[BET])
    end)
end)

describe("short all-ins", function()
    local function three_way(short_stack)
        return hand({ [1] = 1000, [2] = 1000, [3] = short_stack },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd" }, { button = 1 })
    end

    it("does not reopen the betting for players who already acted", function()
        local st = harness.play(three_way(60), { "1 raise 40", "2 call", "3 all_in" })
        local legal = actions.legal(st)
        assert.are.equal(1, st.to_act)
        assert.are.equal(60, legal[CALL])
        assert.is_nil(legal[RAISE])
        assert.is_nil(legal[ALL_IN])
        st = harness.play(st, { "1 call" })
        assert.is_nil(actions.legal(st)[RAISE])
    end)

    it("reopens the betting when the all-in is a full raise", function()
        local st = harness.play(three_way(110), { "1 raise 40", "2 call", "3 all_in" })
        assert.are.same({ min = 180, max = 1000 }, actions.legal(st)[RAISE])
    end)

    it("keeps the minimum raise unchanged after a short all-in", function()
        local st = harness.play(three_way(60), { "1 raise 40", "2 call", "3 all_in" })
        assert.are.equal(30, st.min_raise)
        assert.are.equal(60, st.current_bet)
    end)

    local function four_way(big_blind_stack)
        return hand({ [1] = 130, [2] = big_blind_stack, [3] = 1000, [4] = 1000 },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd", [4] = "Jc Jd" }, { button = 4 })
    end

    it("reopens the betting when several short all-ins add up to a full raise", function()
        local st = harness.play(four_way(190), { "3 raise 100", "4 call", "1 all_in", "2 all_in" })
        assert.are.equal(3, st.to_act)
        assert.are.same({ min = 280, max = 1000 }, actions.legal(st)[RAISE])
    end)

    it("keeps the betting closed while the short all-ins fall short of a full raise", function()
        local st = harness.play(four_way(160), { "3 raise 100", "4 call", "1 all_in", "2 all_in" })
        assert.are.equal(3, st.to_act)
        assert.is_nil(actions.legal(st)[RAISE])
    end)

    it("lets a stack shorter than the bet call for less through call or all_in alike", function()
        local st = hand({ [1] = 1000, [2] = 150 }, { [1] = "As Ad", [2] = "Kc Kd" })
        st = harness.play(st, { "1 raise 400" })
        assert.are.equal(150, actions.legal(st)[CALL])
        local by_call, call_events = harness.act(st, 2, { type = CALL })
        local by_all_in, all_in_events = harness.act(st, 2, { type = ALL_IN })
        assert.are.same(by_all_in, by_call)
        assert.are.same(all_in_events, call_events)
        assert.is_true(call_events[1].all_in)
    end)

    it("treats an all_in equal to the raise maximum as the same move as that raise", function()
        local st = three_way(1000)
        local by_raise, raise_events = harness.act(st, 1, { type = RAISE, amount = 1000 })
        local by_all_in, all_in_events = harness.act(st, 1, { type = ALL_IN })
        assert.are.same(by_raise, by_all_in)
        assert.are.same(raise_events, all_in_events)
        assert.are.equal(RAISE, all_in_events[1].action)
    end)
end)

describe("showdowns", function()
    it("builds side pots for several all-ins of different sizes", function()
        local st = hand({ [1] = 100, [2] = 300, [3] = 600, [4] = 600 },
            { [1] = "Ah Ad", [2] = "Kh Kd", [3] = "Qh Qd", [4] = "Qc Qs" },
            { button = 4, board = "2c 7d 9h Js 4c" })
        local played
        st, played = harness.play(st, { "3 all_in", "4 call", "1 all_in", "2 all_in" })
        assert.is_true(reducer.is_over(st))
        local awards = harness.of_type(played, "pot_awarded")
        assert.are.same({ 400, 600, 600 }, { awards[1].amount, awards[2].amount, awards[3].amount })
        assert.are.same({ { 1 }, { 2 }, { 3, 4 } }, { awards[1].winners, awards[2].winners, awards[3].winners })
        assert.are.same({ [1] = 400, [2] = 600, [3] = 300, [4] = 300 }, harness.stacks_by_seat(st))
    end)

    it("gives the odd chip of a split pot to the first winner left of the button", function()
        local st = hand({ [1] = 1000, [2] = 1000, [3] = 1000 },
            { [1] = "2h 3h", [2] = "4h 5h", [3] = "2c 3c" }, { button = 1, board = "Ac Kc Qd Jd Th" })
        local played
        st, played = harness.play(st, { "1 raise 25", "2 fold", "3 call",
            "3 check", "1 check", "3 check", "1 check", "3 check", "1 check" })
        local award = harness.of_type(played, "pot_awarded")[1]
        assert.are.equal(55, award.amount)
        assert.are.same({ 3, 1 }, award.winners)
        assert.are.same({ 28, 27 }, award.shares)
        assert.are.same({ [1] = 1002, [2] = 995, [3] = 1003 }, harness.stacks_by_seat(st))
    end)

    it("returns the uncalled part of a bet before running out the board", function()
        local st = hand({ [1] = 1000, [2] = 300 }, { [1] = "As Ad", [2] = "Kc Kd" })
        local played
        st, played = harness.play(st, { "1 all_in", "2 all_in" })
        assert.are.same({ "acted", "uncalled_returned", "street_dealt", "street_dealt", "street_dealt",
            "shown", "shown", "pot_awarded", "hand_ended" }, types({ unpack(played, 2) }))
        assert.are.same({ seat = 1, amount = 700, type = "uncalled_returned" }, played[3])
        assert.are.same({ [1] = 1300, [2] = 0 }, harness.stacks_by_seat(st))
    end)

    it("returns the excess when the big blind could only post part of it", function()
        local st = hand({ [1] = 1000, [2] = 6 }, { [1] = "As Ad", [2] = "Kc Kd" }, { button = 1 })
        assert.are.equal(10, st.current_bet)
        local played
        st, played = harness.play(st, { "1 call" })
        local returned = harness.of_type(played, "uncalled_returned")[1]
        assert.are.same({ seat = 1, amount = 4 }, { seat = returned.seat, amount = returned.amount })
        assert.is_true(reducer.is_over(st))
    end)
end)

describe("rake", function()
    local config = { small_blind = 50, big_blind = 100, rake = { percent = 5, cap = 100 } }
    local function heads_up(overrides)
        local cfg = {}
        for k, v in pairs(config) do cfg[k] = v end
        for k, v in pairs(overrides or {}) do cfg[k] = v end
        return hand({ [1] = 10000, [2] = 10000 }, { [1] = "As Ad", [2] = "Kc Kd" }, { config = cfg })
    end
    local to_river = { "1 call", "2 check", "2 bet 400", "1 call",
        "2 check", "1 check", "2 check", "1 check" }

    it("takes the percentage from the pot once the flop is seen", function()
        local st, played = harness.play(heads_up(), to_river)
        assert.are.equal(50, harness.of_type(played, "rake_taken")[1].amount)
        assert.are.equal(950, harness.of_type(played, "pot_awarded")[1].amount)
        assert.are.same({ [1] = 10450, [2] = 9500 }, harness.stacks_by_seat(st))
    end)

    it("respects the cap", function()
        local capped = heads_up({ rake = { percent = 10, cap = 30 } })
        local _, played = harness.play(capped, to_river)
        assert.are.equal(30, harness.of_type(played, "rake_taken")[1].amount)
    end)

    it("takes nothing when the hand ends before the flop", function()
        local st, played = harness.play(heads_up(), { "1 fold" })
        assert.are.equal(0, #harness.of_type(played, "rake_taken"))
        assert.are.equal(100, harness.of_type(played, "pot_awarded")[1].amount)
        assert.are.same({ [1] = 9950, [2] = 10050 }, harness.stacks_by_seat(st))
    end)

    it("rakes a pot won by a fold after the flop", function()
        local _, played = harness.play(heads_up(), { "1 call", "2 check", "2 bet 100", "1 fold" })
        assert.are.equal(10, harness.of_type(played, "rake_taken")[1].amount)
        assert.are.equal(190, harness.of_type(played, "pot_awarded")[1].amount)
    end)
end)

describe("reducer", function()
    it("never changes the state it receives", function()
        local st = hand({ [1] = 1000, [2] = 1000, [3] = 1000 },
            { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd" }, { button = 1 })
        for _, step in ipairs({ { 1, { type = RAISE, amount = 30 } }, { 2, { type = CALL } },
            { 3, { type = FOLD } } }) do
            local before = st
            freeze.assert_unchanged(before, function()
                st = harness.act(before, step[1], step[2])
            end)
        end
        assert.are.equal("flop", st.street)
    end)

    it("rejects actions once the hand is over", function()
        local st = harness.play(hand({ [1] = 1000, [2] = 1000 }, { [1] = "As Ad", [2] = "Kc Kd" }, {}), { "1 fold" })
        local result, err = reducer.apply(st, 2, { type = CHECK })
        assert.is_nil(result)
        assert.are.equal("hand_over", err.code)
    end)

    it("rejects a seat that is not on turn", function()
        local st = hand({ [1] = 1000, [2] = 1000 }, { [1] = "As Ad", [2] = "Kc Kd" })
        local result, err = reducer.apply(st, 2, { type = CALL })
        assert.is_nil(result)
        assert.are.equal("not_your_turn", err.code)
    end)

    it("refuses a move the seat cannot make with a coded error that names the move", function()
        local st = hand({ [1] = 1000, [2] = 1000 }, { [1] = "As Ad", [2] = "Kc Kd" })
        local cases = {
            { { type = CHECK }, "illegal_action" },
            { { type = BET, amount = 40 }, "illegal_action" },
            { { type = RAISE, amount = 11 }, "invalid_amount" },
            { { type = RAISE, amount = 30.5 }, "invalid_amount" },
            { { type = RAISE, amount = 99999 }, "invalid_amount" },
            { { type = "juggle" }, "unknown_action" },
        }
        for _, case in ipairs(cases) do
            local result, err = reducer.apply(st, 1, case[1])
            assert.is_nil(result)
            assert.are.same({ code = case[2], detail = { seat = 1, action = case[1] } }, err)
        end
    end)
end)

describe("action_kinds.AGGRESSIVE", function()
    it("names the kinds an acted event records for a move that raises the bet level", function()
        assert.are.same({ [action_kinds.BET] = true, [action_kinds.RAISE] = true }, action_kinds.AGGRESSIVE)
    end)
end)
