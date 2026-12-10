local harness = require("core/engine/harness")
local view = require("poker/core/engine/view")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CALL = action_kinds.FOLD, action_kinds.CALL

local HOLES = { [1] = "As Ad", [2] = "Kc Kd", [3] = "Qc Qd", [4] = "Jc Jd", [5] = "Tc Td", [6] = "9c 9d" }

local function table_of(count, button)
    local stacks, holes = {}, {}
    for seat = 1, count do
        stacks[seat], holes[seat] = 1000, HOLES[seat]
    end
    return harness.hand({ stacks = stacks, holes = holes, board = "2c 7d 3h 3s 4c", button = button })
end

local function by_seat(list)
    local out = {}
    for _, entry in ipairs(list) do
        out[entry.seat] = entry
    end
    return out
end

describe("view.POSITION_LABELS", function()
    it("labels every position a table can produce", function()
        for count = 2, 6 do
            for _, id in pairs(view.positions((table_of(count, count)))) do
                assert.is_string(view.POSITION_LABELS[id])
            end
        end
        assert.are.equal("HJ", view.POSITION_LABELS.mp)
    end)
end)

describe("view.POSITION_ORDER", function()
    it("lists every labelled position once, from the button round to the cutoff", function()
        assert.are.same({ "btn", "sb", "bb", "utg", "mp", "co" }, view.POSITION_ORDER)
        local labelled = 0
        for _ in pairs(view.POSITION_LABELS) do
            labelled = labelled + 1
        end
        assert.are.equal(labelled, #view.POSITION_ORDER)
    end)
end)

describe("view.public_event", function()
    it("copies an event without the bot reason and leaves the event alone", function()
        local event = { type = "acted", seat = 2, reason = { line = "value" } }
        assert.are.same({ type = "acted", seat = 2 }, view.public_event(event))
        assert.are.equal("value", event.reason.line)
    end)

    it("copies an event that has no reason", function()
        local event = { type = "hand_ended" }
        local copy = view.public_event(event)
        assert.are.same(event, copy)
        assert.are_not.equal(event, copy)
    end)
end)

describe("view.positions", function()
    local function positions(count)
        return view.positions((table_of(count, count)))
    end

    it("names every seat of a full ring", function()
        assert.are.same({ [1] = "sb", [2] = "bb", [3] = "utg", [4] = "mp", [5] = "co", [6] = "btn" }, positions(6))
    end)

    it("drops the middle position as the table shrinks", function()
        assert.are.same({ [1] = "sb", [2] = "bb", [3] = "utg", [4] = "co", [5] = "btn" }, positions(5))
        assert.are.same({ [1] = "sb", [2] = "bb", [3] = "utg", [4] = "btn" }, positions(4))
        assert.are.same({ [1] = "sb", [2] = "bb", [3] = "btn" }, positions(3))
    end)

    it("calls the heads-up button the button and the other seat the big blind", function()
        assert.are.same({ [1] = "bb", [2] = "btn" }, positions(2))
    end)
end)

describe("view.for_seat", function()
    it("hides other players' hole cards and keeps its own", function()
        local st = table_of(3, 3)
        local seen = view.for_seat(st, 2)
        assert.are.same(st.players[2].hole, seen.hole)
        local dealt = {}
        for _, event in ipairs(seen.history) do
            if event.type == "hole_dealt" then
                dealt[#dealt + 1] = event.seat
            end
        end
        assert.are.same({ 2 }, dealt)
    end)

    it("strips the reasons of other seats' decisions but not its own", function()
        local st = harness.act(table_of(3, 3), 3, { type = CALL, reason = { line = "value", equity = 0.9 } })
        st = harness.act(st, 1, { type = CALL, reason = { line = "pot_odds", equity = 0.3 } })
        local acted = harness.of_type(view.for_seat(st, 1).history, "acted")
        assert.is_nil(acted[1].reason)
        assert.are.equal("pot_odds", acted[2].reason.line)
        assert.is_not_nil(harness.of_type(st.log, "acted")[1].reason)
    end)

    it("reports pot, amount to call and opponents still in the hand", function()
        local st = table_of(4, 4)
        local seen = view.for_seat(st, 3)
        assert.are.equal(15, seen.pot)
        assert.are.equal(10, seen.to_call)
        assert.are.equal(3, seen.active_opponents)
        assert.are.same({ small = 5, big = 10, ante = 0 }, seen.blinds)
        st = harness.play(st, { "3 raise 40", "4 fold" })
        assert.are.equal(2, view.for_seat(st, 1).active_opponents)
        assert.are.equal(35, view.for_seat(st, 1).to_call)
    end)

    it("offers legal actions only to the seat on turn", function()
        local st = table_of(3, 3)
        assert.are.equal(3, st.to_act)
        assert.is_true(view.for_seat(st, 3).legal[FOLD])
        assert.is_false(view.for_seat(st, 1).legal[FOLD])
    end)

    it("carries profile ids and positions for every seat", function()
        local st = table_of(3, 3)
        local roster = { { seat = 1, name = "Vos" }, { seat = 2, name = "Rocio", profile_id = "rock" } }
        local seats = by_seat(view.for_seat(st, 1, roster).seats)
        assert.are.equal("rock", seats[2].profile_id)
        assert.are.equal("btn", seats[3].position)
        assert.are.equal("out", seats[4].status)
    end)
end)

describe("view.opponents", function()
    it("lists the other seats still in the hand, in seat order", function()
        local st = harness.play(table_of(4, 4), { "3 fold" })
        local seats = {}
        for _, entry in ipairs(view.opponents(st.players, 1)) do
            seats[#seats + 1] = entry.seat
        end
        assert.are.same({ 2, 4 }, seats)
    end)

    it("reads the seat views of a view the same way", function()
        local st = table_of(3, 3)
        local seen = view.for_seat(st, 1)
        assert.are.equal(#view.opponents(st.players, 1), #view.opponents(seen.seats, 1))
        assert.are.equal(seen.active_opponents, #view.opponents(seen.seats, 1))
    end)
end)
