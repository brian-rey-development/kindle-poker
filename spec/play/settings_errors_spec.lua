local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")
local util = require("poker/core/util")

describe("settings that cannot be saved", function()
    local function snapshot(game)
        return {
            preferences = game:preferences(), drills = util.deep_copy(game:drill_progress()),
            careers_started = game.settings.careers_started,
        }
    end

    local function unchanged_after(call)
        local backend = memory_storage.new()
        local game = play_env.new_game(backend)
        local before = snapshot(game)
        backend.failing = true
        local saved, err = call(game)
        assert.is_nil(saved)
        assert.are.equal("write_failed", err.code)
        assert.are.same(before, snapshot(game))
    end

    it("leave a preference as it was", function()
        unchanged_after(function(game) return game:set_preference("coach", true) end)
    end)

    it("leave the drill progress as it was", function()
        unchanged_after(function(game) return game:note_drill("pot_odds", true) end)
    end)

    it("update the progress a screen already holds once the save works", function()
        local game = play_env.new_game(memory_storage.new())
        local shown = game:drill_progress()
        assert(game:note_drill("pot_odds", true))
        assert.are.equal(1, shown.pot_odds.done)
    end)

    it("stop a new career before anything is erased", function()
        unchanged_after(function(game) return game:new_career() end)
    end)

    it("keep the history when only the career file fails during a new career", function()
        local backend = memory_storage.new()
        local game = play_env.new_game(backend)
        local run = assert(game:sit("home_game", 2500))
        play_env.play_hand(run, play_env.policy(2, "mixed"))
        assert(run:next_hand())
        assert(game:close_table(run))
        local kept, bankroll = #game:records(), game:career().bankroll
        assert.is_true(kept > 0)
        local save = backend.save
        backend.save = function(name, ...)
            if name == "career" then return nil, { code = "write_failed" } end
            return save(name, ...)
        end
        local saved, err = game:new_career()
        assert.is_nil(saved)
        assert.are.equal("write_failed", err.code)
        assert.are.equal(kept, #game:records())
        assert.are.equal(bankroll, game:career().bankroll)
    end)
end)

describe("a first launch on storage that cannot be written", function()
    it("still gives a career in memory and the warning to show", function()
        local backend = memory_storage.new()
        backend.failing = true
        local game = assert(play_env.new_game(backend))
        assert.are.equal("write_failed", game.save_error.code)
        assert.is_false(game:is_over())
        assert.are.equal(20000, game:career().bankroll)
    end)

    it("does the same over a damaged career file", function()
        local backend = memory_storage.new({ career = "{garbage" })
        backend.failing = true
        local game = assert(play_env.new_game(backend))
        assert.is_true(game:recovered_from_damage())
        assert.is_not_nil(game.save_error)
    end)
end)
