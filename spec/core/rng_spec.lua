local rng = require("poker/core/rng")

local REFERENCE_SEED = 20261209

describe("rng", function()
    it("repeats the same sequence for the same seed", function()
        local a, b = rng.new(REFERENCE_SEED), rng.new(REFERENCE_SEED)
        for _ = 1, 1000 do
            assert.are.equal(a:next_float(), b:next_float())
        end
    end)

    it("resumes exactly from a snapshot", function()
        local r = rng.new(REFERENCE_SEED)
        for _ = 1, 50 do r:next_float() end
        local copy = rng.restore(r:snapshot())
        for _ = 1, 100 do
            assert.are.equal(r:next_float(), copy:next_float())
        end
    end)

    it("gives independent streams per label", function()
        local deal, bots = rng.derive(REFERENCE_SEED, "deal"), rng.derive(REFERENCE_SEED, "bots")
        assert.are_not.equal(deal:next_float(), bots:next_float())
    end)

    it("draws below n on the same stream as next_int", function()
        local checked, unchecked = rng.new(11), rng.new(11)
        for _, n in ipairs({ 1, 2, 7, 52, 1000, 2 ^ 32 }) do
            assert.are.equal(checked:next_int(n), unchecked:draw_below(n))
        end
        assert.are.same(rng.snapshot(checked), rng.snapshot(unchecked))
    end)

    it("draws next_int uniformly within range", function()
        local r, counts, draws, n = rng.new(1), {}, 60000, 6
        for _ = 1, draws do
            local v = r:next_int(n)
            assert.is_true(v >= 1 and v <= n)
            counts[v] = (counts[v] or 0) + 1
        end
        for v = 1, n do
            assert.is_true(math.abs(counts[v] - draws / n) < draws / n * 0.05)
        end
    end)

    it("refuses a range outside 1 to 2^32 instead of looping forever", function()
        local r = rng.new(1)
        for _, n in ipairs({ 0, -1, 2 ^ 32 + 1, 2 ^ 40, math.huge, 0 / 0 }) do
            assert.has_error(function() r:next_int(n) end)
        end
        assert.is_true(r:next_int(2 ^ 32) >= 1)
        assert.are.equal(1, r:next_int(1))
    end)
end)
