local fixture = require("fixtures/hand_headsup")
local freeze = require("support/freeze")
local random_play = require("support/random_play")
local history = require("poker/stats/history")
local replay = require("poker/core/engine/replay")
local rng = require("poker/core/rng")
local state = require("poker/core/engine/state")

random_play.install_evaluator()

local CAPACITY = 500
local RANDOM_HANDS = 200
local SEED = 7

local function record(number)
    return { version = 1, hand_number = number, mode = "cash", roster = fixture.hand_record.roster,
        events = fixture.events }
end

local function played_hand(generator)
    local scenario = random_play.scenario(generator)
    local st = state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, 1)
    local final = random_play.play_hand(st, generator)
    return final
end

describe("history store", function()
    it("keeps only the newest 500 hands and lists them newest first", function()
        local store = history.new()
        for number = 1, CAPACITY + 5 do
            store = history.append(store, record(number))
        end
        assert.are.equal(CAPACITY, history.count(store))
        local page = history.list(store, 0, 2)
        assert.are.equal(CAPACITY + 5, page[1].hand_number)
        assert.are.equal(CAPACITY + 4, page[2].hand_number)
        local oldest = history.list(store, CAPACITY - 1, 10)
        assert.are.equal(1, #oldest)
        assert.are.equal(6, oldest[1].hand_number)
    end)

    it("does not modify the store it appends to", function()
        local store = history.append(history.new(), record(1))
        freeze.assert_unchanged(store, function()
            return history.append(store, record(2))
        end)
        assert.are.equal(1, history.count(store))
    end)

    it("summarizes a hand from the seat of the human", function()
        local with_review = freeze.deep_copy(fixture.hand_record)
        local store = history.append(history.new(), with_review)
        local summary = history.list(store, 0, 1)[1]
        assert.are.equal(150, summary.net)
        assert.are.equal(50, summary.big_blind)
        assert.are.equal(300, summary.pot)
        assert.are.equal("flop", summary.street)
        assert.is_false(summary.folded)
        assert.is_false(summary.showdown)
        assert.are.equal(2, summary.verdicts.good)
        assert.are.same(fixture.hand_record.events, history.at(store, 0).events)
    end)

    it("returns an empty page beyond the stored hands", function()
        local store = history.append(history.new(), record(1))
        assert.are.same({}, history.list(store, 5, 10))
        assert.are.same({}, history.list(nil, 0, 10))
    end)
end)

describe("hand replay", function()
    local function collect(iterator)
        local seen = {}
        for st, event in iterator do
            seen[#seen + 1] = { state = st, event = event }
        end
        return seen
    end

    it("walks the fixture hand event by event and ends with the recorded stacks", function()
        local seen = collect(history.replay(fixture.hand_record))
        assert.are.equal(#fixture.events, #seen)
        for i, entry in ipairs(seen) do
            assert.are.equal(fixture.events[i].type, entry.event.type)
        end
        assert.are.same({ 10150, 9850 }, state.stacks(seen[#seen].state))
    end)

    it("rebuilds exactly the log the engine wrote for random hands", function()
        local generator = rng.new(SEED)
        for _ = 1, RANDOM_HANDS do
            local final = played_hand(generator)
            local frames = assert(replay.frames(final.log))
            local rebuilt = frames[#frames].after
            assert.is_true(freeze.deep_equal(final.log, rebuilt.log))
            assert.are.same(state.stacks(final), state.stacks(rebuilt))
        end
    end)

    it("rejects a log whose actions no longer match the engine", function()
        local tampered = freeze.deep_copy(fixture.hand_record)
        tampered.events[6].to = 160
        local iterator, err = history.replay(tampered)
        assert.is_nil(iterator)
        assert.are.equal("replay_mismatch", err.code)
    end)
end)
