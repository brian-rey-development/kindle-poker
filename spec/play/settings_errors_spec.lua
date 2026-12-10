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
end)
