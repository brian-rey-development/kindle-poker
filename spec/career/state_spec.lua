local state = require("poker/career/state")
local util = require("poker/core/util")

describe("career state", function()
    local function fresh()
        return state.new(7, 1)
    end

    it("accepts a career the game created", function()
        assert.is_true(state.valid(fresh()))
    end)

    it("refuses totals that are not finite whole counts", function()
        for _, bad in ipairs({ math.huge, -1, 0 / 0, 1.5, "9" }) do
            assert.is_false(state.valid(util.merge(fresh(), { bankroll = bad })), tostring(bad))
        end
    end)

    it("refuses nested records the game would crash on", function()
        local bad = {
            met = { rival = { hands = {}, net = 0 } },
            busted_by = { rival = "twice" },
            invitations = { home_game = 3 },
            news = { { day = "x", type = "invited" } },
            unlocked_venues = {},
        }
        for key, value in pairs(bad) do
            assert.is_false(state.valid(util.merge(fresh(), { [key] = value })), key)
        end
    end)

    it("refuses a stake or a seat that names no venue", function()
        local stake = { phase = "offered", venue_id = "nowhere", backer = "rival", entry = 10 }
        assert.is_false(state.valid(util.merge(fresh(), { stake = stake })))
        assert.is_false(state.valid(util.merge(fresh(), { seated = { venue_id = "nowhere", chips = 1, buy_in = 1 } })))
    end)

    it("checks the field of a tournament table", function()
        assert.is_true(state.valid_field(nil))
        assert.is_true(state.valid_field({ entrants = 90, remaining = 40, out = { "a" } }))
        assert.is_false(state.valid_field({ entrants = 90, remaining = math.huge, out = {} }))
        assert.is_false(state.valid_field({ entrants = 90, remaining = 40, out = { 1 } }))
    end)
end)
