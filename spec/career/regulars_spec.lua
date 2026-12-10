local regulars = require("poker/career/regulars")

local VENUES = {
    { id = "high", name = "High Room", unlock_bankroll = 5000 },
    { id = "low", name = "Low Room", unlock_bankroll = 100 },
}

local function character(id, venue_ids)
    return { id = id, venues = venue_ids }
end

describe("regulars", function()
    local book = regulars.book(VENUES)

    it("puts met characters first, the most played first, then the rest by their cheapest venue", function()
        local characters = {
            character("c", { "high" }), character("a", { "low" }), character("b", { "low" }),
            character("d", { "high" }),
        }
        local met = { d = { hands = 3 }, b = { hands = 9 } }
        local ids = {}
        for index, entry in ipairs(book.order(characters, met)) do ids[index] = entry.id end
        assert.are.same({ "b", "d", "a", "c" }, ids)
    end)

    it("lists the venues of a character from the cheapest unlock, and the id of an unknown venue", function()
        assert.are.same({ "Low Room", "High Room" }, book.places(character("a", { "high", "low" })))
        assert.are.same({ "Low Room", "ghost" }, book.places(character("a", { "ghost", "low" })))
    end)

    it("does not touch the list it sorts", function()
        local characters = { character("b", { "low" }), character("a", { "low" }) }
        book.order(characters, {})
        assert.are.equal("b", characters[1].id)
    end)
end)
