local game = require("poker/play/game")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

describe("a game", function()
    it("refuses to start without a clock, so a bot turn never fails halfway through a hand", function()
        local deps = play_env.deps(memory_storage.new())
        deps.clock = nil
        local ok, err = pcall(game.new, deps)
        assert.is_false(ok)
        assert.is_truthy(tostring(err):find("clock", 1, true))
    end)
end)
