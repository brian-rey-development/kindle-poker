local cash = require("poker/modes/cash")
local tournament = require("poker/modes/tournament")

describe("cash.config", function()
    it("defaults to a six-handed table with 100 big blinds, rebuys and replacement of busted bots", function()
        local mode = assert(cash.config())
        assert.are.equal("cash", mode.kind)
        assert.are.equal(6, mode.seats)
        assert.are.equal(5000, mode.starting_stack)
        assert.are.same({ { small_blind = 25, big_blind = 50, ante = 0, hands = 0 } }, mode.levels)
        assert.is_true(mode.rebuy)
        assert.is_true(mode.replace_busted)
        assert.is_nil(mode.rake)
    end)

    it("scales the default stack with the big blind and keeps the rake it is given", function()
        local mode = assert(cash.config({ small_blind = 100, big_blind = 200, rake = { percent = 5, cap = 300 } }))
        assert.are.equal(20000, mode.starting_stack)
        assert.are.same({ percent = 5, cap = 300 }, mode.rake)
    end)

    it("names the first invalid option", function()
        local cases = {
            { { seats = 7 }, "seats" },
            { { seats = 1 }, "seats" },
            { { big_blind = 0 }, "big_blind" },
            { { big_blind = 10.5 }, "big_blind" },
            { { small_blind = 80 }, "small_blind" },
            { { ante = -1 }, "ante" },
            { { starting_stack = "100" }, "starting_stack" },
            { { rake = { percent = 150, cap = 10 } }, "rake" },
            { { rake = { percent = 5 } }, "rake" },
        }
        for _, case in ipairs(cases) do
            local mode, err = cash.config(case[1])
            assert.is_nil(mode)
            assert.are.same({ code = "invalid_option", detail = case[2] }, err)
        end
    end)
end)

describe("tournament.config", function()
    it("builds a rising blind structure that ends on a level without a hand limit", function()
        local mode = assert(tournament.config())
        assert.are.equal("tournament", mode.kind)
        assert.is_false(mode.rebuy)
        assert.is_false(mode.replace_busted)
        local previous = { small_blind = 0, big_blind = 0, ante = 0 }
        for i, level in ipairs(mode.levels) do
            assert.is_true(level.small_blind < level.big_blind, "level " .. i)
            assert.is_true(level.big_blind > previous.big_blind, "level " .. i)
            assert.is_true(level.ante >= previous.ante, "level " .. i)
            assert.are.equal(i == #mode.levels and 0 or 10, level.hands)
            previous = level
        end
    end)

    it("starts with a stack of 75 big blinds so the first levels leave room to play", function()
        local mode = assert(tournament.config())
        assert.are.equal(75 * mode.levels[1].big_blind, mode.starting_stack)
    end)

    it("takes the number of hands per level and rejects bad options", function()
        assert.are.equal(4, assert(tournament.config({ hands_per_level = 4 })).levels[1].hands)
        local mode, err = tournament.config({ seats = 9 })
        assert.is_nil(mode)
        assert.are.equal("seats", err.detail)
    end)
end)
