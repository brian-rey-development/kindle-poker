local play_env = require("support/play_env")
local store = require("poker/play/store")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local START, SETTLED, LATER = 20000, 30000, 25000

local function counting(backend)
    local backup = backend.backup
    backend.copies = 0
    backend.backup = function(...)
        backend.copies = backend.copies + 1
        return backup(...)
    end
    return backend
end

describe("the copy of the career that a power cut cannot tear", function()
    local backend, writer, doc

    before_each(function()
        backend = counting(play_env.backend(START))
        writer = store.new(backend)
        doc = writer:load_career()
    end)

    local function with_bankroll(amount)
        return util.update(doc, { career = util.update(doc.career, { bankroll = amount }) })
    end

    local function bankroll_after_a_power_cut()
        backend.files.career = ""
        return store.new(backend):load_career().career.bankroll
    end

    it("can wait until the screen is painted", function()
        assert(writer:save_career(with_bankroll(SETTLED), store.COPY_LATER))
        assert.are.equal(0, backend.copies)
        writer:pay_copy()
        assert.are.equal(backend.files.career, backend.files.career_synced)
    end)

    it("is written before an unsynced save replaces the file", function()
        assert(writer:save_career(with_bankroll(SETTLED), store.COPY_LATER))
        assert(writer:save_career(with_bankroll(LATER), store.UNSYNCED))
        assert.are.equal(SETTLED, bankroll_after_a_power_cut())
    end)

    it("is still written when the app is killed before it", function()
        assert(writer:save_career(with_bankroll(SETTLED), store.COPY_LATER))
        local restarted = store.new(backend)
        restarted:load_career()
        assert(restarted:save_career(with_bankroll(LATER), store.UNSYNCED))
        assert.are.equal(SETTLED, bankroll_after_a_power_cut())
    end)

    it("is never replaced by a damaged file", function()
        assert(writer:save_career(with_bankroll(SETTLED)))
        backend.files.career = "damaged"
        local restarted = store.new(backend)
        restarted:load_career()
        restarted:pay_copy()
        assert.are.equal(SETTLED, bankroll_after_a_power_cut())
    end)

    it("is left for after the result when a hand ends", function()
        local venue = venues.get("home_game")
        local run = assert(play_env.new_game(backend):sit(venue.id, venue.buy_in.min))
        local copies = backend.copies
        run:advance()
        while not run:hand_finished() do
            assert(run:human_act(run:advice().recommended))
            run:advance()
        end
        assert.are.equal(copies, backend.copies)
        run:annotate(true)
        assert.are.equal(copies + 1, backend.copies)
    end)
end)
