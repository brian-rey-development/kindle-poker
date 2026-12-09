local cards = require("poker/core/cards")
local combos = require("poker/core/combos")

local PAIR_CLASSES, SUITED_CLASSES, OFFSUIT_CLASSES = 13, 78, 78

describe("combos", function()
    describe("index", function()
        it("maps every pair of cards to a distinct slot in 1..1326", function()
            local seen, count = {}, 0
            for c1 = 0, 50 do
                for c2 = c1 + 1, 51 do
                    local index = combos.index(c1, c2)
                    assert.is_nil(seen[index])
                    assert.is_true(index >= 1 and index <= combos.COUNT)
                    seen[index], count = true, count + 1
                end
            end
            assert.are.equal(combos.COUNT, count)
        end)

        it("round-trips through cards and ignores argument order", function()
            for index = 1, combos.COUNT do
                local c1, c2 = combos.cards(index)
                assert.is_true(c1 < c2)
                assert.are.equal(index, combos.index(c1, c2))
                assert.are.equal(index, combos.index(c2, c1))
            end
        end)
    end)

    describe("hand classes", function()
        it("orders pairs, then suited, then offsuit, each from high to low", function()
            local expected = { [1] = "AA", [2] = "KK", [13] = "22", [14] = "AKs", [15] = "AQs", [25] = "A2s",
                [26] = "KQs", [91] = "32s", [92] = "AKo", [93] = "AQo", [169] = "32o" }
            for class, name in pairs(expected) do
                assert.are.equal(name, combos.class_name(class))
                assert.are.equal(class, combos.parse_class(name))
            end
        end)

        it("has the textbook number of combos per class", function()
            local total = 0
            for class = 1, combos.CLASS_COUNT do
                local size = #combos.class_combos(class)
                local name = combos.class_name(class)
                local expected = (#name == 2 and 6) or (name:sub(3) == "s" and 4) or 12
                assert.are.equal(expected, size, name)
                total = total + size
            end
            assert.are.equal(combos.COUNT, total)
            assert.are.equal(PAIR_CLASSES + SUITED_CLASSES + OFFSUIT_CLASSES, combos.CLASS_COUNT)
        end)

        it("classifies each combo into the class that lists it", function()
            for class = 1, combos.CLASS_COUNT do
                for _, index in ipairs(combos.class_combos(class)) do
                    local c1, c2 = combos.cards(index)
                    assert.are.equal(class, combos.class_of(c1, c2))
                end
            end
        end)

        it("tells suited from offsuit hands", function()
            local ace_king_suited = combos.class_of(cards.parse("As"), cards.parse("Ks"))
            local ace_king_offsuit = combos.class_of(cards.parse("As"), cards.parse("Kd"))
            assert.are.equal("AKs", combos.class_name(ace_king_suited))
            assert.are.equal("AKo", combos.class_name(ace_king_offsuit))
        end)

        it("rejects unknown class names", function()
            local class, err = combos.parse_class("AXs")
            assert.is_nil(class)
            assert.are.equal("invalid_class", err.code)
        end)
    end)

    describe("ranges", function()
        it("expands class names into weighted combo slots", function()
            local range = assert(combos.range({ "QQ", "ats" }, 2))
            local count = 0
            for index, weight in pairs(range) do
                local c1, c2 = combos.cards(index)
                assert.are.equal(2, weight)
                assert.is_truthy(({ QQ = true, ATs = true })[combos.class_name(combos.class_of(c1, c2))])
                count = count + 1
            end
            assert.are.equal(10, count)
        end)

        it("gives each class its own weight", function()
            local range = assert(combos.weighted_range({ AA = 5, KK = 1 }))
            local aces = combos.class_combos(combos.parse_class("AA"))
            local kings = combos.class_combos(combos.parse_class("KK"))
            assert.are.equal(5, range[aces[1]])
            assert.are.equal(1, range[kings[6]])
        end)

        it("fails on a bad class without returning a partial range", function()
            local range, err = combos.range({ "AA", "ZZ" })
            assert.is_nil(range)
            assert.are.equal("invalid_class", err.code)
        end)
    end)
end)
