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

    describe("stepping", function()
        it("moves one millisecond on every read by default", function()
            local fake = clock.stepping()
            assert.are.equal(1, fake.now_ms())
            assert.are.equal(2, fake.now_ms())
            assert.are.equal(3, fake.now_ms())
        end)

        it("moves by the step it is given and keeps each clock apart", function()
            local slow, other = clock.stepping(3), clock.stepping()
            assert.are.equal(3, slow.now_ms())
            assert.are.equal(6, slow.now_ms())
            assert.are.equal(1, other.now_ms())
        end)
    end)

    describe("frozen", function()
        it("stays at zero unless told where to stand", function()
            local fake = clock.frozen()
            assert.are.equal(0, fake.now_ms())
            assert.are.equal(0, fake.now_ms())
            assert.are.equal(40, clock.frozen(40).now_ms())
        end)
    end)
end)
