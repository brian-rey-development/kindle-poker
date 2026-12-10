local context = require("poker/ai/context")
local estimate = require("poker/ai/estimate")
local harness = require("core/engine/harness")
local profiles = require("poker/ai/profiles")
local rng = require("poker/core/rng")
local view = require("poker/core/engine/view")

local STACK = 1000
local SEED = 77
local BUDGET_MS = 20
local SLOW_STEP_MS = 3

local function ticking(step)
    local now = 0
    return {
        now_ms = function()
            now = now + step
            return now
        end,
    }
end

local function rolled_state(step)
    local st = harness.hand({
        stacks = { [1] = STACK, [2] = STACK },
        holes = { [1] = "Ac Kd", [2] = "7c 6d" },
        board = "Ah 9s 4c",
        button = 1,
    })
    local seat_view = view.for_seat(st, 1, { { seat = 1 }, { seat = 2 } })
    local ctx = context.new(seat_view, profiles.get("tag"), "hard", rng.new(SEED), ticking(step), BUDGET_MS)
    local value = estimate.equity(ctx)
    return rng.snapshot(ctx.roll), value
end

describe("estimate.equity", function()
    it("leaves the decision's random stream where it was whatever the clock speed", function()
        local fast = rolled_state(1)
        local slow = rolled_state(SLOW_STEP_MS)
        assert.are.same(fast, slow)
    end)

    it("is the same number for the same seed", function()
        local _, first = rolled_state(1)
        local _, second = rolled_state(1)
        assert.are.equal(first, second)
    end)
end)
