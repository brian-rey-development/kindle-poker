local moods = require("support/moods")
local session = require("poker/core/engine/session")

local VICTIM, WINNER = moods.VICTIM, moods.WINNER
local new_session, lost_big_pot = moods.new_session, moods.lost_big_pot
local CHEAP_RAISE, COSTLY_RAISE = 20, 120

describe("seat moods", function()
    it("start calm", function()
        local s = new_session()
        for seat = 1, moods.SEATS do
            assert.are.equal(0, session.mood(s, seat))
        end
    end)

    it("heat up for the seat that loses a very big pot and nobody else", function()
        local s = lost_big_pot(new_session())
        assert.is_true(session.mood(s, VICTIM) > 0)
        assert.are.equal(0, session.mood(s, WINNER))
    end)

    it("heat up when a strong hand loses at showdown, but only if it cost something", function()
        local cheap = moods.beaten_with_a_flush(new_session(), CHEAP_RAISE)
        local costly = moods.beaten_with_a_flush(new_session(), COSTLY_RAISE)
        assert.are.equal(0, session.mood(cheap, VICTIM))
        assert.is_true(session.mood(costly, VICTIM) > 0)
    end)

    it("rank a big loss above a bad beat and cool down to calm after a number of hands", function()
        local big = lost_big_pot(new_session())
        local beaten = moods.beaten_with_a_flush(new_session(), COSTLY_RAISE)
        assert.is_true(session.mood(big, VICTIM) > session.mood(beaten, VICTIM))
        local hands = moods.hands_until_calm(big)
        assert.is_true(hands ~= nil and hands > 1, "a loss should linger for several hands")
    end)

    it("survive a snapshot and restore, and old snapshots without moods read as calm", function()
        local hot = lost_big_pot(new_session())
        local restored = assert(session.restore(session.snapshot(hot)))
        assert.are.equal(session.mood(hot, VICTIM), session.mood(restored, VICTIM))
        local old = session.snapshot(hot)
        old.moods = nil
        assert.are.equal(0, session.mood(assert(session.restore(old)), VICTIM))
    end)

    it("reject a snapshot with damaged moods", function()
        for _, broken in ipairs({ "hot", { [VICTIM] = 2 }, { [VICTIM] = "hot" } }) do
            local snapshot = session.snapshot(new_session())
            snapshot.moods = broken
            local restored, err = session.restore(snapshot)
            assert.is_nil(restored)
            assert.are.equal("invalid_snapshot", err.code)
        end
    end)

    it("do not pass to the player who replaces a busted seat", function()
        local holes = { [1] = "6c 2d", [VICTIM] = "As Ad", [WINNER] = "Ks Kd" }
        local steps = { "1 fold", "2 all_in", "3 call" }
        local played = moods.hand_of(new_session({ replace_busted = true }), holes, "Kh 3d 9s 4c 5h", steps)
        local after = moods.finish(played)
        assert.are.equal("open", after.seats[VICTIM].status)
        assert.are.equal(0, session.mood(after, VICTIM))
    end)
end)
