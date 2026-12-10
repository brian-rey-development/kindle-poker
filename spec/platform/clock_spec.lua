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

describe("platform clock calendar", function()
    local function day(year, yday)
        return clock.day_number({ year = year, yday = yday })
    end

    it("gives consecutive numbers to consecutive days across a new year", function()
        assert.are.equal(1, day(2027, 1) - day(2026, 365))
        assert.are.equal(1, day(2029, 1) - day(2028, 366))
        assert.are.equal(1, day(2101, 1) - day(2100, 365))
    end)
end)
