require("support/ai_fallbacks").install()

local cards = require("poker/core/cards")
local combo_index = require("support/combo_index")
local pressure = require("poker/coach/pressure")

local EPSILON = 1e-9
local BOARD = assert(cards.parse_list("Ks Kd 8c 8h 3s"))
local HERO = assert(cards.parse_list("7d 2d"))

local function combo(text)
    local c1, c2 = unpack(assert(cards.parse_list(text)))
    return combo_index.of(c1, c2)
end

local function model()
    local blocked = {}
    for _, list in ipairs({ HERO, BOARD }) do
        for _, card in ipairs(list) do
            blocked[card] = true
        end
    end
    return pressure.model(blocked, BOARD)
end

describe("pressure.fold_probability", function()
    it("gives the profile rate for a bet of two thirds of the pot against an average range", function()
        local pot_after = 350
        local call = 0.28 * pot_after
        assert.is_true(math.abs(pressure.fold_probability(0.5, call, pot_after, 0.5) - 0.5) < EPSILON)
    end)

    it("grows with the size of the bet and shrinks against a stronger range", function()
        local small = pressure.fold_probability(0.5, 10, 100, 0.5)
        local big = pressure.fold_probability(0.5, 40, 100, 0.5)
        local strong = pressure.fold_probability(0.5, 40, 100, 0.8)
        assert.is_true(small < big)
        assert.is_true(strong < big)
    end)

    it("never reaches certainty", function()
        assert.is_true(pressure.fold_probability(1, 900, 1000, 0) <= 0.9)
    end)
end)

describe("pressure.range_strength", function()
    it("is one half for every possible hand and ranks stronger hands higher", function()
        local board_model = model()
        local everything = {}
        for _, index in ipairs(board_model.order) do
            everything[index] = 1
        end
        assert.is_true(math.abs(pressure.range_strength(board_model, everything) - 0.5) < EPSILON)
        local strong = pressure.range_strength(board_model, { [combo("Ac Qc")] = 1 })
        local weak = pressure.range_strength(board_model, { [combo("4c 5c")] = 1 })
        assert.is_true(strong > weak)
    end)
end)

describe("pressure.continuing_range", function()
    local range = { [combo("Ac Qc")] = 1, [combo("4c 5c")] = 1 }

    it("keeps the strongest hands up to the share asked and splits the hand on the line", function()
        local board_model = model()
        local half = pressure.continuing_range(board_model, range, 0.5)
        assert.are.same({ [combo("Ac Qc")] = 1 }, half)
        local quarter = pressure.continuing_range(board_model, range, 0.25)
        assert.are.same({ [combo("Ac Qc")] = 0.5 }, quarter)
    end)

    it("keeps every hand when nothing folds", function()
        assert.are.same(range, pressure.continuing_range(model(), range, 1))
    end)
end)
