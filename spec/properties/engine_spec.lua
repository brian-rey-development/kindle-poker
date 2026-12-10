local actions = require("poker/core/engine/actions")
local freeze = require("support/freeze")
local gen = require("support/gen")
local reducer = require("poker/core/engine/reducer")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local ILLEGAL_CODES = {
    not_your_turn = true, unknown_action = true, illegal_action = true, invalid_amount = true, hand_over = true,
}
local MAX_REJECTION_CHECKS_PER_HAND = 3
local CHECK_EVERY_PERCENT = 30

local function first_event(events, kind)
    for _, event in ipairs(events) do
        if event.type == kind then
            return event
        end
    end
end

local function sum_of(events, kind, field)
    local sum = 0
    for _, event in ipairs(events) do
        sum = sum + (event.type == kind and event[field] or 0)
    end
    return sum
end

local function sum_list(list)
    local sum = 0
    for _, value in ipairs(list) do
        sum = sum + value
    end
    return sum
end

local function played(r, scenario, on_step)
    local st, start_events = gen.new_hand(scenario)
    local final, events, trace = gen.play_hand(st, r, on_step)
    local all = { unpack(start_events) }
    for _, event in ipairs(events) do
        all[#all + 1] = event
    end
    return final, all, trace
end

local function payouts_by_seat(events)
    local paid = {}
    for _, event in ipairs(events) do
        if event.type == "pot_awarded" then
            for i, seat in ipairs(event.winners) do
                paid[seat] = (paid[seat] or 0) + event.shares[i]
            end
        end
    end
    return paid
end

local function cover_of(final, seat)
    local mine, cover = final.players[seat].total_committed, 0
    for _, other in ipairs(final.players) do
        cover = cover + math.min(other.total_committed, mine)
    end
    return cover
end

local function illegal_amounts(range)
    return { range.min - 1, range.max + 1, range.min + 0.5, 0 / 0, "100", -range.min, 1 / 0, true, 2 ^ 53 }
end

local function illegal_attempts(st, legal)
    local seat = st.to_act
    local list = {
        { seat = seat % #st.players + 1, action = { type = FOLD }, code = "not_your_turn" },
        { seat = seat, action = { type = "dance" }, code = "unknown_action" },
        { seat = seat, action = nil, code = "unknown_action" },
        { seat = seat, action = FOLD, code = "unknown_action" },
        { seat = seat, action = {}, code = "unknown_action" },
        { seat = 0, action = { type = FOLD }, code = "not_your_turn" },
    }
    for _, kind in ipairs({ CHECK, CALL, ALL_IN }) do
        if not legal[kind] then
            list[#list + 1] = { seat = seat, action = { type = kind }, code = "illegal_action" }
        end
    end
    for _, kind in ipairs({ BET, RAISE }) do
        local range = legal[kind]
        for _, amount in ipairs(illegal_amounts(range or { min = 10, max = 20 })) do
            list[#list + 1] = { seat = seat, action = { type = kind, amount = amount },
                code = range and "invalid_amount" or "illegal_action" }
        end
    end
    return list
end

local function assert_rejections(st, legal, ctx)
    freeze.assert_unchanged(st, function()
        for _, attempt in ipairs(illegal_attempts(st, legal)) do
            ctx.case = "illegal " .. gen.inspect(attempt.action) .. " by seat " .. attempt.seat
            local next_state, err = reducer.apply(st, attempt.seat, attempt.action)
            assert.is_nil(next_state)
            assert.is_true(ILLEGAL_CODES[err.code] == true, "unexpected code " .. tostring(err.code))
            assert.are.equal(attempt.code, err.code, gen.inspect(attempt.action))
        end
    end)
end

local function assert_legal_accepted(st, legal)
    freeze.assert_unchanged(st, function()
        local before = st.to_act
        for _, kind in ipairs({ FOLD, CHECK, CALL, ALL_IN }) do
            if legal[kind] then
                assert.is_table(reducer.apply(st, before, { type = kind }))
            end
        end
        for _, kind in ipairs({ BET, RAISE }) do
            local range = legal[kind]
            for _, amount in ipairs(range and { range.min, range.max } or {}) do
                assert.is_table(reducer.apply(st, before, { type = kind, amount = amount }))
            end
        end
    end)
end

local function assert_turn_is_live(st)
    local p = st.players[st.to_act]
    assert.are.equal("active", p.status, "seat " .. st.to_act .. " is " .. p.status)
    assert.is_true(p.stack > 0)
end

local function distance_from_button(button, seat, seats)
    return (seat - button - 1) % seats
end

local function assert_split(award, button, seats)
    local count = #award.winners
    local base, extra = math.floor(award.amount / count), award.amount % count
    for i = 1, count do
        assert.are.equal(base + (i <= extra and 1 or 0), award.shares[i], "share " .. i)
        if i > 1 then
            local previous = distance_from_button(button, award.winners[i - 1], seats)
            assert.is_true(previous < distance_from_button(button, award.winners[i], seats),
                "winners are not in order from the left of the button")
        end
    end
end

local function assert_winners_best(award, final, events)
    local values = {}
    for _, event in ipairs(events) do
        if event.type == "shown" then
            values[event.seat] = event.hand_value
        end
    end
    local pot = final.pots[award.pot_index]
    local eligible = {}
    for _, seat in ipairs(pot.eligible) do
        eligible[seat] = true
    end
    local best = values[award.winners[1]]
    for _, seat in ipairs(award.winners) do
        assert.is_true(eligible[seat], "seat " .. seat .. " won a pot it was not eligible for")
        assert.are.equal(best, values[seat])
    end
    for seat in pairs(eligible) do
        assert.is_true(values[seat] == nil or values[seat] <= (best or math.huge), "a better hand lost the pot")
    end
end

local coverage = { side_pots = 0, split_pots = 0, odd_chips = 0, rake = 0 }

local function note_coverage(events)
    local pots_awarded = 0
    for _, event in ipairs(events) do
        if event.type == "pot_awarded" then
            pots_awarded = pots_awarded + 1
            coverage.split_pots = coverage.split_pots + (#event.winners > 1 and 1 or 0)
            local odd = #event.winners > 1 and event.amount % #event.winners > 0
            coverage.odd_chips = coverage.odd_chips + (odd and 1 or 0)
        end
    end
    coverage.side_pots = coverage.side_pots + (pots_awarded > 1 and 1 or 0)
    coverage.rake = coverage.rake + (first_event(events, "rake_taken") and 1 or 0)
end

local function assert_settlement(final, events, scenario)
    note_coverage(events)
    local start = first_event(events, "hand_started")
    local rake, paid = sum_of(events, "rake_taken", "amount"), payouts_by_seat(events)
    local initial, awarded, committed = gen.total_stacks(scenario), sum_of(events, "pot_awarded", "amount"), 0
    for seat, p in ipairs(final.players) do
        committed = committed + p.total_committed
        local expected = start.stacks[seat] - p.total_committed + (paid[seat] or 0)
        assert.are.equal(expected, p.stack, "stack of seat " .. seat)
        assert.is_true((paid[seat] or 0) <= cover_of(final, seat), "seat " .. seat .. " won more than it covers")
        assert.is_true(p.status ~= "folded" or paid[seat] == nil, "a folded seat was paid")
    end
    assert.are.equal(committed, awarded + rake)
    local total = 0
    for _, p in ipairs(final.players) do
        total = total + p.stack
    end
    assert.are.equal(initial - rake, total)
    for _, award in ipairs(events) do
        if award.type == "pot_awarded" then
            assert.are.equal(award.amount, sum_list(award.shares))
            assert_split(award, start.button, #final.players)
            assert_winners_best(award, final, events)
        end
    end
end

describe("engine properties", function()
    it("keeps every chip, never gives the turn to a folded or all-in seat and settles side pots exactly", function()
        gen.property("hand settlement", {}, function(r, ctx)
            local scenario = gen.scenario(r)
            ctx.case = function()
                return "seats " .. gen.inspect(scenario.seat_stacks) .. " config " .. gen.inspect(scenario.config)
            end
            local committed_sum = gen.total_stacks(scenario)
            local final, events = played(r, scenario, function(st)
                assert_turn_is_live(st)
                local on_table = 0
                for _, p in ipairs(st.players) do
                    on_table = on_table + p.stack + p.total_committed
                end
                assert.are.equal(committed_sum, on_table)
            end)
            assert.is_true(reducer.is_over(final))
            assert_settlement(final, events, scenario)
        end)
        for name, count in pairs(coverage) do
            assert.is_true(count >= 5, "the generator rarely reached " .. name .. " (" .. count .. ")")
        end
    end)

    it("rejects an illegal action with a code and leaves the state as it was, and accepts every legal one", function()
        gen.property("rejection and immutability", { cases = 150 }, function(r, ctx)
            local scenario = gen.scenario(r)
            local checks = 0
            local final = played(r, scenario, function(st, legal)
                if checks < MAX_REJECTION_CHECKS_PER_HAND and gen.chance(r, CHECK_EVERY_PERCENT) then
                    checks = checks + 1
                    assert_rejections(st, legal, ctx)
                    assert_legal_accepted(st, legal)
                end
            end)
            ctx.case = "the finished hand"
            freeze.assert_unchanged(final, function()
                for _, seat in ipairs({ 1, 2 }) do
                    local next_state, err = reducer.apply(final, seat, { type = CHECK })
                    assert.is_nil(next_state)
                    assert.are.equal("hand_over", err.code)
                end
                assert.are.same({ fold = false, check = false }, actions.legal(final))
            end)
        end)
    end)

    it("replays the same hand from the same scenario and the same actions", function()
        gen.property("replay determinism", {}, function(r, ctx)
            local seed_for_scenario = gen.int(r, 1, 1000000)
            local scenario = gen.scenario(gen.rng(seed_for_scenario, "scenario"))
            local again = gen.scenario(gen.rng(seed_for_scenario, "scenario"))
            assert.are.same(scenario, again)
            local final, events, trace = played(r, scenario)
            ctx.case = function()
                return "scenario seed " .. seed_for_scenario .. " moves " .. gen.inspect(trace)
            end
            local st, replayed_events = gen.new_hand(again)
            local all = { unpack(replayed_events) }
            for _, move in ipairs(trace) do
                local new_events
                st, new_events = reducer.apply(st, move.seat, move.action)
                assert(st, "the replayed move was rejected")
                for _, event in ipairs(new_events) do
                    all[#all + 1] = event
                end
            end
            assert.are.same(final, st)
            assert.are.same(events, all)
        end)
    end)
end)
