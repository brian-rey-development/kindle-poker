local fixture = require("fixtures/hand_headsup")
local harness = require("core/engine/harness")
local actions = require("poker/core/engine/actions")
local freeze = require("support/freeze")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE = action_kinds.BET, action_kinds.RAISE

local C = harness.C

local function without_shares(event)
    local copy = freeze.deep_copy(event)
    copy.shares = nil
    return copy
end

local function fixture_hand()
    return harness.hand({
        config = fixture.config,
        stacks = { [1] = 10000, [2] = 10000 },
        button = 1,
        holes = { [1] = "As Kd", [2] = "7h 7c" },
        board = "Kh 9c 2d",
    })
end

local function bot_reason(index)
    return fixture.events[index].reason
end

describe("the shared heads-up fixture", function()
    it("deals the same opening state the other lanes code against", function()
        local st, events = fixture_hand()
        local expected = fixture.preflop_hero_to_act
        for _, field in ipairs({ "config", "hand_number", "button", "street", "board", "deck", "players",
            "to_act", "current_bet", "min_raise", "pots", "log" }) do
            assert.are.same(expected[field], st[field], field)
        end
        assert.are.same(fixture.legal_preflop_hero, actions.legal(st))
        assert.are.same({ unpack(fixture.events, 1, 5) }, events)
    end)

    it("produces the fixture events action by action", function()
        local st = fixture_hand()
        local script = {
            { 1, { type = RAISE, amount = 150 } },
            { 2, { type = CALL, reason = bot_reason(7) } },
            { 2, { type = CHECK, reason = bot_reason(9) } },
            { 1, { type = BET, amount = 200 } },
            { 2, { type = FOLD, reason = bot_reason(11) } },
        }
        local produced = {}
        for _, step in ipairs(script) do
            local events
            st, events = harness.act(st, step[1], step[2])
            for _, event in ipairs(events) do
                produced[#produced + 1] = without_shares(event)
            end
        end
        local expected = {}
        for i = 6, #fixture.events do
            expected[#expected + 1] = fixture.events[i]
        end
        assert.are.same(expected, produced)
        assert.is_nil(st.to_act)
        assert.are.same({ 10150, 9850 }, { st.players[1].stack, st.players[2].stack })
        assert.are.equal(C("Kh"), st.board[1])
    end)
end)
