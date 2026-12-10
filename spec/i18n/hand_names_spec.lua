local cards = require("poker/core/cards")
local hand_description = require("poker/core/hand_description")
local i18n = require("poker/i18n/init")

local function name_of(lang, text)
    local list = assert(cards.parse_list(text))
    return hand_description.render(hand_description.describe(list), i18n.new(lang))
end

local ENGLISH = {
    { "Ah 9c 7d 4s 2h Kd Jc", "High card, ace" },
    { "As Ah 8d 7c 4d 2h 3c", "Pair of aces" },
    { "Kd Kh 9d 9c 2h 3s 4c", "Two pair, kings and nines" },
    { "Qs Qh Qd 9c 2h 3s 5c", "Three of a kind, queens" },
    { "Th 9c 8d 7s 6h Kd 2c", "Ten-high straight" },
    { "Ah Jh 8h 5h 2h Kd Qc", "Ace-high flush" },
    { "Jc Jd Jh 4c 4d 9s 2h", "Full house, jacks full of fours" },
    { "8c 8d 8h 8s Ac 3d 4h", "Four of a kind, eights" },
    { "9h 8h 7h 6h 5h Kd 2c", "Nine-high straight flush" },
    { "Ts Js Qs Ks As 2d 3h", "Royal flush" },
}

local SPANISH = {
    { "As Ah 8d 7c 4d 2h 3c", "Par de ases" },
    { "Qc Qd Qh Qs 2c 3d 4h", "Póker de damas" },
    { "Qs Qh Qd 9c 2h 3s 5c", "Trío de damas" },
}

describe("hand names", function()
    for _, case in ipairs(ENGLISH) do
        it("name " .. case[1] .. " in English as " .. case[2], function()
            assert.are.equal(case[2], name_of("en", case[1]))
        end)
    end

    it("name the queen as a dama in Spanish", function()
        for _, case in ipairs(SPANISH) do
            assert.are.equal(case[2], name_of("es", case[1]))
        end
        assert.are.equal("la dama", i18n.new("es")("hand.rank_the.Q"))
    end)
end)
