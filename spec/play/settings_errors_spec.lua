local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

describe("settings that cannot be saved", function()
    local function unchanged_after(call)
        local backend = memory_storage.new()
        local game = play_env.new_game(backend)
        local before = {
            preferences = game:preferences(), drills = {}, careers_started = game.settings.careers_started,
        }
        backend.failing = true
        local saved, err = call(game)
        assert.is_nil(saved)
        assert.are.equal("write_failed", err.code)
        assert.are.same(before, game.settings)
    end

    it("leave a preference as it was", function()
        unchanged_after(function(game) return game:set_preference("coach", true) end)
    end)

    it("leave the drill progress as it was", function()
        unchanged_after(function(game) return game:note_drill("pot_odds", true) end)
    end)

    it("stop a new career before anything is erased", function()
        unchanged_after(function(game) return game:new_career() end)
    end)
end)
