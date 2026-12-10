local ladder = require("poker/career/ladder")
local state = require("poker/career/state")
local venues = require("poker/career/venues")
local util = require("poker/core/util")

local function venue_of(kind)
    for _, venue in ipairs(venues.all()) do
        if venue.kind == kind then return venue end
    end
end

local function career_with(changes)
    return util.merge(state.new(1), changes)
end

describe("ladder", function()
    it("tells a tournament from a cash table", function()
        assert.is_true(ladder.is_tournament(venue_of("tournament")))
        assert.is_false(ladder.is_tournament(venue_of("cash")))
    end)

    it("locks a venue the career has not reached", function()
        local top = venues.all()[#venues.all()]
        assert.are.equal(ladder.LOCKED, ladder.status(career_with({}), top))
    end)

    it("puts playable venues before waiting ones and locked ones last, whatever the input order", function()
        local career = career_with({})
        local all = venues.all()
        local sorted = {}
        for index = #all, 1, -1 do sorted[#sorted + 1] = all[index] end
        table.sort(sorted, ladder.order(career))
        local last_rank = 0
        local rank_of = { open = 1, today = 1, waiting = 2, short = 2, locked = 3 }
        for _, venue in ipairs(sorted) do
            local rank = rank_of[ladder.status(career, venue)]
            assert.is_true(rank >= last_rank)
            last_rank = rank
        end
    end)
end)
