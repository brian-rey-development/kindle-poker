local util = require("poker/core/util")

describe("util copies", function()
    it("copies a map one level deep", function()
        local inner = { 1 }
        local original = { a = 1, inner = inner }
        local copy = util.copy(original)
        copy.a = 2
        assert.are.equal(1, original.a)
        assert.are.equal(inner, copy.inner)
    end)

    it("merges over a base without changing either input", function()
        local base, extra = { a = 1, b = 2 }, { b = 3, c = 4 }
        assert.are.same({ a = 1, b = 3, c = 4 }, util.merge(base, extra))
        assert.are.same({ a = 1, b = 2 }, base)
        assert.are.same({ a = 1, b = 2 }, util.merge(base))
    end)

    it("copies nested tables all the way down", function()
        local original = { list = { { 1, 2 }, { 3 } }, name = "x" }
        local copy = util.deep_copy(original)
        copy.list[1][1] = 9
        assert.are.equal(1, original.list[1][1])
        assert.are.same({ list = { { 9, 2 }, { 3 } }, name = "x" }, copy)
        assert.are.equal(5, util.deep_copy(5))
    end)
end)

describe("util lists", function()
    it("turns a list into a set", function()
        assert.are.same({ a = true, b = true }, util.set_of({ "a", "b", "a" }))
    end)

    it("appends without changing the list and keeps the newest entries within a limit", function()
        local list = { 1, 2, 3 }
        assert.are.same({ 1, 2, 3, 4 }, util.append_capped(list, 4))
        assert.are.same({ 3, 4 }, util.append_capped(list, 4, 2))
        assert.are.same({ 1, 2, 3 }, list)
    end)
end)

describe("util numbers", function()
    it("rounds halves up", function()
        assert.are.equal(3, util.round(2.5))
        assert.are.equal(2, util.round(2.49))
        assert.are.equal(-2, util.round(-2.5))
    end)

    it("clamps into a range and lets the high end win when the range is inverted", function()
        assert.are.equal(1, util.clamp(5, 0, 1))
        assert.are.equal(0, util.clamp(-5, 0, 1))
        assert.are.equal(0.5, util.clamp(0.5, 0, 1))
        assert.are.equal(1, util.clamp(3, 2, 1))
    end)
end)

describe("util.fail", function()
    it("returns nil and a coded error", function()
        local value, err = util.fail("broken", 7)
        assert.is_nil(value)
        assert.are.same({ code = "broken", detail = 7 }, err)
        assert.is_nil(select(2, util.fail("plain")).detail)
    end)
end)

describe("util.memo", function()
    it("builds a value once and returns it from then on", function()
        local cache, builds = util.memo(), 0
        local function make(n)
            builds = builds + 1
            return n * 2
        end
        assert.are.equal(6, cache.fetch("k", make, 3))
        assert.are.equal(6, cache.fetch("k", make, 99))
        assert.are.equal(1, builds)
    end)

    it("peeks without building and stores false values", function()
        local cache = util.memo()
        assert.is_nil(cache.peek("k"))
        cache.put("k", false)
        assert.is_false(cache.peek("k"))
        assert.is_false(cache.fetch("k", error))
    end)

    it("forgets the oldest key at capacity and does not renew a key on a hit", function()
        local cache = util.memo(2)
        cache.put("a", 1)
        cache.put("b", 2)
        assert.are.equal(1, cache.peek("a"))
        cache.put("c", 3)
        assert.is_nil(cache.peek("a"))
        assert.are.equal(2, cache.peek("b"))
        assert.are.equal(3, cache.peek("c"))
    end)

    it("keeps one slot for a key that is put twice", function()
        local cache = util.memo(2)
        cache.put("a", 1)
        cache.put("a", 2)
        cache.put("b", 3)
        assert.are.equal(2, cache.peek("a"))
        assert.are.equal(3, cache.peek("b"))
    end)
end)

describe("util counts", function()
    it("accepts finite whole numbers from the minimum up", function()
        assert.is_true(util.is_count(0))
        assert.is_true(util.is_count(5, 5))
        assert.is_false(util.is_count(4, 5))
        assert.is_false(util.is_count(-1))
        assert.is_false(util.is_count(1.5))
    end)

    it("refuses infinity, NaN and anything that is not a number", function()
        for _, value in ipairs({ math.huge, -math.huge, 0 / 0, "3", true }) do
            assert.is_false(util.is_count(value))
        end
        assert.is_false(util.is_finite(math.huge))
        assert.is_true(util.is_finite(-2.5))
    end)
end)
