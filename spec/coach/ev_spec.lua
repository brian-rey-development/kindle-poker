local cards = require("poker/core/cards")
local ev = require("poker/coach/ev")
local preflop = require("poker/ai/preflop")
local rng = require("poker/core/rng")

local BUDGET_MS = 40

local function first_to_act()
    local hole = assert(cards.parse_list("As Ks"))
    return {
        seat = 1, hole = hole, board = {}, street = "preflop", button = 1,
        blinds = { small = 25, big = 50, ante = 0 }, pot = 75, to_call = 50,
        legal = { fold = true, check = false, call = 50, raise = { min = 100, max = 5000 }, all_in = 5000 },
        seats = {
            { seat = 1, stack = 5000, committed = 0, status = "active", position = "btn" },
            { seat = 2, stack = 4950, committed = 50, status = "active", position = "bb" },
        },
        active_opponents = 1, history = {},
    }
end

local function ticking_clock()
    local now = 0
    return { now_ms = function()
        now = now + 1
        return now
    end }
end

describe("the coach before the flop", function()
    it("reads the equity against rivals who have not acted from the table, without sampling", function()
        local view = first_to_act()
        local analysis = assert(ev.analyze(view, rng.new(1), ticking_clock(), BUDGET_MS))
        assert.are.equal(preflop.equity(preflop.class_of(view.hole), 1), analysis.equity)
        assert.are.equal(0, analysis.stderr)
    end)
end)
