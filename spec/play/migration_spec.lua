local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local OLD_SEATED_CHIPS = 8000

local function old_career(changes)
    local base = {
        version = 1, id = "career-9", seed = 9, bankroll = 120000, peak_bankroll = 180000, hands = 340,
        biggest_pot = 20000, unlocked_venues = { bar = true, club = true, casino_1_2 = true },
        met = { ch_001 = { hands = 80, net = 500 } }, trophies = { { venue_id = "torneo_casino", hand_number = 7 } },
        busted_by = { ch_002 = 1 }, over = false, started_at = 1700000000,
    }
    for key, value in pairs(changes or {}) do base[key] = value end
    return base
end

local function backend_with(career, extra)
    local backend = memory_storage.new()
    local doc = { version = 1, career = career, runs = 4, last_session = { venue_id = "club", bought_in = 5000,
        chips = 7000, hands = 30 } }
    for key, value in pairs(extra or {}) do doc[key] = value end
    assert(backend.save("career", doc))
    return backend
end

describe("a save from the first ladder", function()
    it("loads into the current version with the old venues renamed and nothing lost", function()
        local game = play_env.new_game(backend_with(old_career()))
        local current = game:career()
        assert.are.equal(state.VERSION, current.version)
        assert.are.same({ 120000, 180000, 340, 20000 },
            { current.bankroll, current.peak_bankroll, current.hands, current.biggest_pot })
        assert.is_true(current.unlocked_venues.home_game and current.unlocked_venues.westbury_arms
            and current.unlocked_venues.central_club)
        assert.are.same({ { venue_id = "casino_championship", hand_number = 7 } }, current.trophies)
        assert.are.equal("westbury_arms", game:last_session().venue_id)
        assert.are.equal(80, current.met.ch_001.hands)
        assert.is_nil(current.started_at)
    end)

    it("starts the new systems from the beginning", function()
        local current = play_env.new_game(backend_with(old_career())):career()
        assert.are.same({ 1, 0 }, { current.day, current.reputation })
        assert.are.same({}, current.invitations)
        assert.are.same({}, current.news)
        assert.are.same({}, current.results)
        assert.is_nil(current.stake)
    end)

    it("gives a table that was open back to the bankroll, because the old table cannot go on", function()
        local seated = { venue_id = "bar", kind = "cash", buy_in = 5000, chips = OLD_SEATED_CHIPS }
        local entry = { venue_id = "bar", run_id = 1, hands = 3, bought_in = 5000, snapshot = {} }
        local game = play_env.new_game(backend_with(old_career({ seated = seated }), { table = entry }))
        assert.are.equal(120000 + OLD_SEATED_CHIPS, game:career().bankroll)
        assert.is_nil(game:career().seated)
        assert.is_nil(game:resume_info())
    end)

    it("is written back as the current version and read again without a second migration", function()
        local backend = backend_with(old_career())
        local game = play_env.new_game(backend)
        game:rest()
        local again = play_env.new_game(memory_storage.copy_of(backend))
        assert.are.equal(state.VERSION, again:career().version)
        assert.are.equal(2, again:career().day)
    end)

    it("keeps every venue that was open reachable, even when the new ladder asks for more", function()
        local current = play_env.new_game(backend_with(old_career({ bankroll = 30000, peak_bankroll = 30000,
            unlocked_venues = { bar = true, mesa_alta = true } }))):career()
        assert.is_true(current.unlocked_venues.mayfair_private)
        for _, venue in ipairs(venues.all()) do assert.is_boolean(current.unlocked_venues[venue.id]) end
    end)
end)

describe("a damaged current save", function()
    it("is refused when the new progress fields are wrong, and the game starts a fresh career", function()
        local backend = play_env.backend(20000)
        local doc = assert(backend.load("career"))
        doc.career.reputation = -3
        assert(backend.save("career", doc))
        local game = play_env.new_game(backend)
        assert.are.equal(0, game:career().reputation)
        assert.are.equal(20000, game:career().bankroll)
    end)
end)
