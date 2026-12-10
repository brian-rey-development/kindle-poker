local career = require("poker/career/career")
local state = require("poker/career/state")
local util = require("poker/core/util")

local HOME = "home_game"

local function seated_with(kind, chips, buy_in)
    return util.merge(state.new(1), {
        bankroll = 1000, peak_bankroll = 1000,
        seated = { venue_id = HOME, kind = kind, chips = chips, buy_in = buy_in },
    })
end

describe("giving a table's money back", function()
    it("returns the chips of a cash table and raises the peak", function()
        local refunded = career.refund(seated_with("cash", 3000, 2500))
        assert.are.equal(4000, refunded.bankroll)
        assert.are.equal(4000, refunded.peak_bankroll)
        assert.is_nil(refunded.seated)
    end)

    it("returns the buy-in of a tournament, not its chips", function()
        assert.are.equal(1500, career.refund(seated_with("tournament", 9000, 500)).bankroll)
    end)

    it("changes nothing when nobody is seated", function()
        local current = state.new(1)
        assert.are.equal(current, career.refund(current))
    end)

    it("still pays the cash chips when the player stands up", function()
        local left = career.leave(seated_with("cash", 3000, 2500), HOME, 3000, 10)
        assert.are.equal(4000, left.bankroll)
        assert.is_nil(left.seated)
    end)
end)
