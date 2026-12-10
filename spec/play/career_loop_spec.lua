local facts = require("poker/stats/facts")
local hall = require("poker/play/hall")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")
local random_play = require("support/random_play")
local ladder = require("support/ladder")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local HERO = 1
local HANDS = 40
local STARTING_BANKROLL = 20000
local RICH = 2000000

local function sum_of(list)
    local total = 0
    for _, value in ipairs(list) do total = total + value end
    return total
end

local function events_of(record, kind)
    local out = {}
    for _, event in ipairs(record.events) do
        if event.type == kind then out[#out + 1] = event end
    end
    return out
end

local function rake_of(record)
    local total = 0
    for _, event in ipairs(events_of(record, "rake_taken")) do total = total + event.amount end
    return total
end

local function table_chips_balance(record)
    local started, ended = events_of(record, "hand_started")[1], events_of(record, "hand_ended")[1]
    return sum_of(started.stacks) - sum_of(ended.stacks) - rake_of(record)
end

local function play_table(g, run, hands, policy)
    local played = 0
    for _ = 1, hands do
        play_env.play_hand(run, policy)
        played = played + 1
        local worth = g:career().bankroll + (g:career().seated and g:career().seated.chips or 0)
        assert.are.equal(worth, g:career().bankroll + play_env.hero_stack(run))
        if run:is_over() or not run:next_hand() then break end
    end
    return played
end

local function nets_of(records)
    local total = 0
    for _, record in ipairs(records) do total = total + facts.summarize(record.events, HERO).net end
    return total
end

describe("a career at the home game", function()
    local backend = memory_storage.new()
    local g = play_env.new_game(backend)
    assert(g:set_preference("coach", true))

    it("starts with the bankroll of a new career and nothing seated", function()
        assert.are.equal(STARTING_BANKROLL, g:career().bankroll)
        assert.is_nil(g:career().seated)
        assert.is_nil(g:resume_info())
    end)

    it("takes the buy-in out of the bankroll and keeps bankroll plus table chips equal to what was owned", function()
        local run = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        assert.are.equal(STARTING_BANKROLL - ladder.HOME_BUY_IN, g:career().bankroll)
        local played = play_table(g, run, HANDS, play_env.policy(11, "mixed"))
        assert.is_true(played > 5)
        local last = g:close_table(run)
        assert.are.equal(played, last.hands)
        assert.are.equal(STARTING_BANKROLL - ladder.HOME_BUY_IN + last.chips, g:career().bankroll)
        assert.are.equal(STARTING_BANKROLL + nets_of(g:records()), g:career().bankroll)
        assert.is_nil(g:career().seated)
    end)

    it("keeps the hands, the reviews and the stats of what was played", function()
        local records = g:records()
        assert.is_true(#records > 5)
        assert.are.equal(#records, g:career().hands)
        assert.is_table(records[2].review)
        for _, record in ipairs(records) do
            assert.are.equal(0, table_chips_balance(record))
            for _, event in ipairs(record.events) do assert.is_nil(event.reason) end
        end
        assert.is_true(g:observed(records[1].roster[2].character_id).hands >= 1)
    end)

    it("shows the last session to the result screen", function()
        local last = g:last_session()
        assert.are.equal(ladder.HOME, last.venue_id)
        assert.are.equal(ladder.HOME_BUY_IN, last.bought_in)
        assert.is_nil(g:resume_info())
    end)
end)

describe("the review of a finished hand", function()
    local function first_record(coach)
        local g = play_env.new_game(memory_storage.new())
        assert(g:set_preference("coach", coach))
        local run = assert(g:sit(ladder.HOME, ladder.HOME_BUY_IN))
        play_env.play_hand(run, play_env.policy(11, "mixed"))
        run:annotate(true)
        return g:records()[1]
    end

    it("runs only while the coach is on", function()
        assert.is_nil(first_record(false).review)
        assert.is_table(first_record(true).review)
    end)
end)

describe("a casino table with rake", function()
    it("takes the rake from the pots and never creates or loses a chip", function()
        local g = play_env.new_game(play_env.rich_backend(RICH))
        local run = assert(g:sit(ladder.CAPPED, venues.get(ladder.CAPPED).buy_in.min))
        play_table(g, run, HANDS, play_env.policy(5, "mixed"))
        g:close_table(run)
        local raked = 0
        for _, record in ipairs(g:records()) do
            assert.are.equal(0, table_chips_balance(record))
            raked = raked + rake_of(record)
        end
        assert.is_true(raked > 0)
        assert.are.equal(RICH + nets_of(g:records()), g:career().bankroll)
    end)
end)

describe("the hall of fame", function()
    it("keeps the best careers first and drops the worst past twenty", function()
        local entries
        for peak = 1, 25 do
            entries = hall.with(entries, { id = "c" .. peak, peak_bankroll = peak * 1000, hands = peak })
        end
        assert.are.equal(20, #entries)
        assert.are.equal(25000, entries[1].peak_bankroll)
        assert.are.equal(6000, entries[20].peak_bankroll)
    end)

    it("files two careers that started from the same seed as two entries", function()
        local cheapest = venues.get(ladder.HOME).buy_in.min
        local g = play_env.new_game(play_env.backend(cheapest + 100))
        for round = 1, 2 do
            local run = assert(g:sit(ladder.HOME, cheapest))
            play_table(g, run, 200, play_env.policy(9, "shove"))
            g:close_table(run)
            assert.is_true(g:is_over())
            assert.are.equal(round, #g:hall_entries())
            g:new_career()
            assert.is_nil(g:career().seated)
            local doc = g.ledger.doc
            doc.career.bankroll, doc.career.peak_bankroll = cheapest + 100, cheapest + 100
        end
        local first, second = g:hall_entries()[1], g:hall_entries()[2]
        assert.are.equal(first.seed, second.seed)
        assert.are_not.equal(first.id, second.id)
    end)
end)

describe("busting the career", function()
    it("ends it for good when the bankroll cannot cover the cheapest buy-in, and files it in the hall", function()
        local cheapest = venues.get(ladder.HOME).buy_in.min
        local backend = play_env.backend(cheapest + 100)
        local g = play_env.new_game(backend)
        local run = assert(g:sit(ladder.HOME, cheapest))
        play_table(g, run, 200, play_env.policy(9, "shove"))
        g:close_table(run)
        assert.is_true(g:is_over())
        assert.are.equal(1, #g:hall_entries())
        assert.are.equal(g:summary().peak_bankroll, g:hall_entries()[1].peak_bankroll)
        local reloaded = play_env.new_game(memory_storage.copy_of(backend))
        assert.is_true(reloaded:is_over())
        assert.are.equal(1, #reloaded:hall_entries())
    end)
end)
