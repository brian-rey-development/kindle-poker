local ladder = require("support/ladder")
local payouts = require("poker/career/payouts")
local venues = require("poker/career/venues")

describe("tournament payouts", function()
    it("pay floor(field * paid fraction) places and nothing after them", function()
        for _, venue in ipairs(ladder.tournaments()) do
            local places = payouts.places(venue)
            assert.are.equal(math.floor(venue.field * venue.paid_fraction), places, venue.id)
            assert.is_true(payouts.prize(venue, places) > 0, venue.id)
            assert.are.equal(0, payouts.prize(venue, places + 1), venue.id)
            assert.are.equal(0, payouts.prize(venue, nil), venue.id)
        end
    end)

    it("add up to the prize pool to the cent, which is the field times the entry minus the fee", function()
        for _, venue in ipairs(ladder.tournaments()) do
            local total = 0
            for _, prize in ipairs(ladder.payout_schedule(venue)) do total = total + prize end
            assert.are.equal(venue.field * (venue.buy_in.min - venue.fee), total, venue.id)
            assert.are.equal(venues.prize_pool(venue), total, venue.id)
        end
    end)

    it("never grow from a better place to a worse one, and the last paid place beats the entry", function()
        for _, venue in ipairs(ladder.tournaments()) do
            local schedule = ladder.payout_schedule(venue)
            for place = 2, #schedule do
                assert.is_true(schedule[place] <= schedule[place - 1], venue.id .. " place " .. place)
            end
            assert.is_true(schedule[#schedule] > venue.buy_in.min, venue.id)
        end
    end)

    it("make first place more than double second place in a big field", function()
        local venue = venues.get("world_championship")
        local schedule = ladder.payout_schedule(venue)
        assert.is_true(schedule[1] > 2 * schedule[2])
    end)
end)
