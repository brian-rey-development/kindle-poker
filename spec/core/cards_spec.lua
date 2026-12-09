local cards = require("poker/core/cards")
local rng = require("poker/core/rng")

describe("cards", function()
    it("round-trips every card through text", function()
        for card = 0, 51 do
            assert.are.equal(card, cards.parse(cards.format(card)))
        end
    end)

    it("rejects malformed text with an error code", function()
        for _, text in ipairs({ "", "A", "1s", "Ax", "Asd" }) do
            local card, err = cards.parse(text)
            assert.is_nil(card)
            assert.are.equal("invalid_card", err.code)
        end
    end)

    it("shuffles into a permutation without touching the input", function()
        local deck = cards.deck()
        local shuffled = cards.shuffle(deck, rng.new(7))
        assert.are.same(cards.deck(), deck)
        table.sort(shuffled)
        assert.are.same(deck, shuffled)
    end)
end)
