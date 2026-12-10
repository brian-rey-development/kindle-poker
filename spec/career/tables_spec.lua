local ai_fallbacks = require("support/ai_fallbacks")
local harness = require("core/engine/harness")
local state = require("poker/career/state")
local tables = require("poker/career/tables")

ai_fallbacks.install()

local career = require("poker/career/career")
local library = require("poker/ai/library")
local profiles = require("poker/ai/profiles")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local venues = require("poker/career/venues")

local SEED = 77
local HOME = "home_game"
local LOW_RAKE_VENUE, CAPPED_RAKE_VENUE = "westbury_arms", "fremont_room"
local ALL_IN_STACK = 100000
local HERO, VILLAIN = 1, 2

local function build(venue_id, current)
    local mode, roster = tables.build(current or state.new(1), venue_id, rng.new(SEED))
    return assert(mode), roster
end

local function ids_of(list)
    local ids = {}
    for _, character in ipairs(list) do
        ids[character.id] = true
    end
    return ids
end

describe("tables.build", function()
    it("builds a table a session accepts for every venue", function()
        for _, venue in ipairs(venues.all()) do
            local mode, roster = build(venue.id)
            assert.are.equal(venue.kind, mode.kind, venue.id)
            assert.are.equal(venue.seats, #roster, venue.id)
            assert.are.equal(venue.seats, mode.seats, venue.id)
            local created = assert(session.new(mode, roster, SEED))
            assert.is_truthy(session.start_hand(created))
        end
    end)

    it("seats the human first and one distinct character of the venue in every other seat", function()
        for _, venue in ipairs(venues.all()) do
            local _, roster = build(venue.id)
            local allowed, seen = ids_of(library.for_venue(venue.id)), {}
            assert.are.equal(1, roster[1].seat)
            assert.is_nil(roster[1].character_id)
            for i = 2, #roster do
                local info = roster[i]
                assert.are.equal(i, info.seat)
                assert.is_true(allowed[info.character_id], venue.id .. " " .. info.character_id)
                assert.is_nil(seen[info.character_id], "duplicate " .. info.character_id)
                seen[info.character_id] = true
                assert.is_not_nil(profiles.get(info.profile_id))
                assert.is_truthy(info.difficulty)
            end
        end
    end)

    it("plays cash with the venue blinds and rake, and a stack inside the buy-in", function()
        for _, venue in ipairs(venues.all()) do
            if venue.kind == "cash" then
                local mode = build(venue.id)
                local level = mode.levels[1]
                assert.are.equal(venue.small_blind, level.small_blind)
                assert.are.equal(venue.big_blind, level.big_blind)
                assert.are.same(venue.rake, mode.rake)
                assert.is_true(mode.replace_busted)
                assert.is_true(mode.starting_stack >= venue.buy_in.min and mode.starting_stack <= venue.buy_in.max)
            end
        end
    end)

    it("starts a tournament at the venue blinds with the venue stack and rising blinds", function()
        for _, venue in ipairs(venues.all()) do
            if venue.kind == "tournament" then
                local mode = build(venue.id)
                assert.are.equal(venue.starting_stack, mode.starting_stack)
                assert.are.equal(venue.small_blind, mode.levels[1].small_blind)
                assert.are.equal(venue.big_blind, mode.levels[1].big_blind)
                for i = 2, #mode.levels do
                    assert.is_true(mode.levels[i].big_blind > mode.levels[i - 1].big_blind)
                end
            end
        end
    end)

    it("seats the human with exactly the chips of the buy-in", function()
        local amount = venues.get(HOME).buy_in.min + 500
        local seated = assert(career.sit(state.new(1), HOME, amount))
        local mode, roster = build(HOME, seated)
        local created = assert(session.new(mode, roster, SEED))
        assert.are.equal(amount, created.seats[1].stack)
    end)

    it("stores a neutral marker for the human and no display name", function()
        local _, roster = build(HOME)
        assert.are.equal(HERO, roster[1].seat)
        assert.are.equal("hero", roster[1].name)
    end)

    it("reports an unknown venue", function()
        local mode, err = tables.build(state.new(1), "nowhere", rng.new(SEED))
        assert.is_nil(mode)
        assert.are.equal("unknown_venue", err.code)
    end)
end)

describe("tables.default_buy_in", function()
    it("is a hundred big blinds kept inside the buy-in range of every cash venue", function()
        for _, venue in ipairs(venues.all()) do
            local wanted = 100 * venue.big_blind
            local expected = math.min(venue.buy_in.max, math.max(venue.buy_in.min, wanted))
            assert.are.equal(expected, tables.default_buy_in(venue), venue.id)
        end
    end)

    it("is what a fresh cash table starts with", function()
        local venue = venues.get(HOME)
        local mode = build(HOME)
        assert.are.equal(tables.default_buy_in(venue), mode.starting_stack)
    end)
end)

describe("tables.replace_busted", function()
    local function table_with_open_seat()
        local mode, roster = build(HOME)
        local created = assert(session.new(mode, roster, SEED))
        local seats = {}
        for i, entry in ipairs(created.seats) do
            seats[i] = entry
        end
        seats[3] = { seat = 3, stack = 0, status = "open" }
        local open = {}
        for k, v in pairs(created) do
            open[k] = v
        end
        open.seats = seats
        return open
    end

    it("picks a character of the venue that is not already at the table", function()
        local open = table_with_open_seat()
        local allowed = ids_of(library.for_venue(HOME))
        for seed = 1, 30 do
            local info, stack = tables.replace_busted(state.new(1), open, HOME, rng.new(seed))
            assert.are.equal(3, info.seat)
            assert.are.equal(open.mode.starting_stack, stack)
            assert.is_true(allowed[info.character_id])
            for _, entry in ipairs(open.seats) do
                assert.are_not.equal(entry.info and entry.info.character_id, info.character_id)
            end
            assert.is_truthy(session.seat(open, info, stack))
        end
    end)

    it("fails when no seat is open", function()
        local mode, roster = build(HOME)
        local full = assert(session.new(mode, roster, SEED))
        local info, err = tables.replace_busted(state.new(1), full, HOME, rng.new(SEED))
        assert.is_nil(info)
        assert.are.equal("no_open_seat", err.code)
    end)
end)

describe("rake at career venues", function()
    local function rake_of_showdown(venue_id, steps)
        local venue = venues.get(venue_id)
        local st = harness.hand({
            stacks = { [HERO] = ALL_IN_STACK, [VILLAIN] = ALL_IN_STACK },
            holes = { [HERO] = "Ah Kh", [VILLAIN] = "2c 7d" },
            board = "Qh Jh Th 3c 4d", button = HERO,
            config = { seats = 2, small_blind = venue.small_blind, big_blind = venue.big_blind, rake = venue.rake },
        })
        local _, events = harness.play(st, steps)
        local taken = harness.of_type(events, "rake_taken")[1]
        local paid = 0
        for _, award in ipairs(harness.of_type(events, "pot_awarded")) do
            paid = paid + award.amount
        end
        return taken and taken.amount or 0, paid
    end

    local CHECK_DOWN = { "1 call", "2 check", "2 check", "1 check", "2 check", "1 check", "2 check", "1 check" }

    it("takes the venue percent of a small pot and passes the rest to the winner", function()
        local venue = venues.get(LOW_RAKE_VENUE)
        local pot = 2 * venue.big_blind
        local expected = math.floor(pot * venue.rake.percent / 100)
        local rake, paid = rake_of_showdown(LOW_RAKE_VENUE, CHECK_DOWN)
        assert.are.equal(expected, rake)
        assert.are.equal(pot - expected, paid)
    end)

    it("stops at the cap of the venue on a big pot", function()
        local venue = venues.get(CAPPED_RAKE_VENUE)
        local rake, paid = rake_of_showdown(CAPPED_RAKE_VENUE, { "1 all_in", "2 call" })
        assert.are.equal(venue.rake.cap, rake)
        assert.are.equal(2 * ALL_IN_STACK - venue.rake.cap, paid)
    end)
end)
