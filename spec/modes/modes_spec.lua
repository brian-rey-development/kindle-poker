local cash = require("poker/modes/cash")
local structure = require("support/structure")
local tournament = require("poker/modes/tournament")
local util = require("poker/core/util")

local LADDER = {
    { small_blind = 10, big_blind = 20, ante = 0, hands = 5 },
    { small_blind = 20, big_blind = 40, ante = 0, hands = 0 },
}

local CASH = { seats = 6, small_blind = 25, big_blind = 50, starting_stack = 100 }

local function cash_with(changes)
    return cash.config(util.merge(CASH, changes))
end

describe("cash.config", function()
    it("builds one level from the blinds and replaces busted bots unless told otherwise", function()
        local mode = assert(cash_with({ starting_stack = 5000 }))
        assert.are.equal("cash", mode.kind)
        assert.are.equal(6, mode.seats)
        assert.are.equal(5000, mode.starting_stack)
        assert.are.same({ { small_blind = 25, big_blind = 50, ante = 0, hands = 0 } }, mode.levels)
        assert.is_true(mode.replace_busted)
        assert.is_false(assert(cash_with({ replace_busted = false })).replace_busted)
        assert.is_nil(mode.rake)
    end)

    it("keeps the rake it is given", function()
        local mode = assert(cash_with({ rake = { percent = 5, cap = 300 } }))
        assert.are.same({ percent = 5, cap = 300 }, mode.rake)
    end)

    it("names the first invalid option", function()
        local cases = {
            { { seats = 7 }, "seats" },
            { { seats = 1 }, "seats" },
            { { small_blind = false }, "small_blind" },
            { { big_blind = 0 }, "big_blind" },
            { { big_blind = 10.5 }, "big_blind" },
            { { small_blind = 80 }, "small_blind" },
            { { ante = -1 }, "ante" },
            { { starting_stack = false }, "starting_stack" },
            { { starting_stack = "100" }, "starting_stack" },
            { { starting_stack = math.huge }, "starting_stack" },
            { { rake = { percent = 150, cap = 10 } }, "rake" },
            { { rake = { percent = 5 } }, "rake" },
        }
        for _, case in ipairs(cases) do
            local mode, err = cash_with(case[1])
            assert.is_nil(mode)
            assert.are.same({ code = "invalid_option", detail = case[2] }, err)
        end
    end)
end)

describe("tournament.config", function()
    it("takes the blind ladder and the replacement rule from the caller", function()
        local mode = assert(tournament.config({
            seats = 6, starting_stack = 1500, levels = LADDER, replace_busted = false,
        }))
        assert.are.equal("tournament", mode.kind)
        assert.are.equal(LADDER, mode.levels)
        assert.is_false(mode.replace_busted)
        local field = assert(tournament.config({
            seats = 6, starting_stack = 1500, levels = LADDER, replace_busted = true,
        }))
        assert.is_true(field.replace_busted)
    end)

    it("rejects a missing or broken ladder and other bad options", function()
        local ladder_without_end = { { small_blind = 10, big_blind = 20, ante = 0, hands = 5 } }
        local cases = {
            { { seats = 9, starting_stack = 1500, levels = LADDER }, "seats" },
            { { seats = 6, levels = LADDER }, "starting_stack" },
            { { seats = 6, starting_stack = 1500 }, "levels" },
            { { seats = 6, starting_stack = 1500, levels = {} }, "levels" },
            { { seats = 6, starting_stack = 1500, levels = ladder_without_end }, "levels" },
            { { seats = 6, starting_stack = 1500, levels = { { big_blind = 20, ante = 0, hands = 0 } } }, "levels" },
            { { seats = 6, starting_stack = 1500, levels = LADDER }, "replace_busted" },
        }
        for _, case in ipairs(cases) do
            local mode, err = tournament.config(case[1])
            assert.is_nil(mode)
            assert.are.equal(case[2], err.detail)
        end
    end)

    it("lets the specs build a ladder that rises and ends without a hand limit", function()
        local mode = assert(structure.tournament())
        local previous = { big_blind = 0, ante = 0 }
        for i, level in ipairs(mode.levels) do
            assert.is_true(level.small_blind < level.big_blind and level.big_blind > previous.big_blind, "level " .. i)
            assert.is_true(level.ante >= previous.ante, "level " .. i)
            assert.are.equal(i == #mode.levels and 0 or 10, level.hands)
            previous = level
        end
    end)
end)
