local clock = require("poker/platform/clock")

describe("platform clock", function()
    it("reads the monotonic time of KOReader in milliseconds", function()
        local saved = package.loaded["ui/time"]
        package.loaded["ui/time"] = {
            monotonic = function() return 7 end,
            to_ms = function(value) return value * 1000 end,
        }
        local ok, now = pcall(clock.now_ms)
        package.loaded["ui/time"] = saved
        assert.is_true(ok)
        assert.are.equal(7000, now)
    end)
end)
