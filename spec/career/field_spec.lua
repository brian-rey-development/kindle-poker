local blinds = require("poker/career/blinds")
local field = require("poker/career/field")
local payouts = require("poker/career/payouts")
local rng = require("poker/core/rng")
local venues = require("poker/career/venues")

local WORLD = venues.get("world_championship")
local SEATS = WORLD.seats

describe("the field of a tournament", function()
    it("starts full and says how many are left, how many are paid and when the final table begins", function()
        local current = field.new(WORLD)
        assert.are.same({ entrants = 2000, remaining = 2000, paid = 300, in_the_money = false, final_table = false },
            field.status(current, WORLD))
        local paid = field.bust(current, {}, 1700)
        assert.is_true(field.status(paid, WORLD).in_the_money)
        local last = field.bust(paid, {}, paid.remaining - SEATS)
        assert.is_true(field.status(last, WORLD).final_table)
    end)

    it("loses at most one player per other table and none when nobody is left elsewhere", function()
        local generator = rng.new(5)
        assert.are.equal(0, field.drop(0, SEATS, 1000, 1000, generator))
        for _ = 1, 200 do
            local dropped = field.drop(60, SEATS, 100000, 1000, generator)
            assert.is_true(dropped >= 0 and dropped <= 10)
        end
    end)

    it("thins out faster as the blinds grow against the average stack", function()
        local function lost(big_blind)
            local generator, total = rng.new(9), 0
            for _ = 1, 400 do total = total + field.drop(600, SEATS, big_blind, 40000, generator) end
            return total
        end
        assert.is_true(lost(4000) > lost(200))
    end)

    it("keeps the chips of the whole field constant when it computes the average stack away from the table", function()
        local at_table = 5 * WORLD.starting_stack
        local average = field.average_stack(WORLD, at_table, WORLD.field - SEATS)
        local others = (WORLD.field - SEATS) * average
        assert.is_true(math.abs(others + at_table - field.total_chips(WORLD)) < 1)
        assert.are.equal(0, field.average_stack(WORLD, at_table, 0))
    end)

    it("seats a player from another table with about the average stack and never more than is left", function()
        local generator, average = rng.new(3), 30000
        for _ = 1, 100 do
            local stack = field.refill_stack(average, 10 ^ 9, generator)
            assert.is_true(stack >= 0.6 * average - 1 and stack <= 1.4 * average)
        end
        assert.are.equal(500, field.refill_stack(average, 500, generator))
    end)

    it("remembers who busted out, a few at a time, so the same people do not come back", function()
        local current = field.new(WORLD)
        for round = 1, 30 do current = field.bust(current, { "ch_00" .. (round % 9 + 1), "ch_0" .. round + 10 }, 2) end
        assert.is_true(#current.out <= 40)
        assert.are.equal(2000 - 30 * 4, current.remaining)
    end)

    it("ends every tournament with the field at the final table, however large it is", function()
        for _, venue in ipairs(venues.all()) do
            if venue.kind == "tournament" then
                local current, generator, hands = field.new(venue), rng.new(11), 0
                local ladder = blinds.ladder(venue)
                while current.remaining > venue.seats and hands < 4000 do
                    hands = hands + 1
                    local level = ladder[math.min(#ladder, math.floor(hands / 6) + 1)]
                    local elsewhere = current.remaining - venue.seats
                    local average = field.average_stack(venue, venue.seats * venue.starting_stack, elsewhere)
                    current = field.bust(current, {}, field.drop(elsewhere, venue.seats, level.big_blind, average,
                        generator))
                end
                assert.is_true(current.remaining <= venue.seats, venue.id)
            end
        end
    end)
end)

describe("the blind levels of a tournament", function()
    local function tournaments()
        local out = {}
        for _, venue in ipairs(venues.all()) do
            if venue.kind == "tournament" then out[#out + 1] = venue end
        end
        return out
    end

    it("begin at the blinds of the venue, rise on every level and end on an open last level", function()
        for _, venue in ipairs(tournaments()) do
            local ladder = blinds.ladder(venue)
            assert.are.equal(venue.small_blind, ladder[1].small_blind, venue.id)
            assert.are.equal(venue.big_blind, ladder[1].big_blind, venue.id)
            for index = 2, #ladder do
                assert.is_true(ladder[index].big_blind > ladder[index - 1].big_blind, venue.id)
            end
            assert.are.equal(0, ladder[#ladder].hands, venue.id)
            assert.is_true(ladder[#ladder].big_blind >= blinds.final_big_blind(venue), venue.id)
        end
    end)

    it("leave the final table with about fifteen big blinds each, and add antes only on the later levels", function()
        local ladder = blinds.ladder(WORLD)
        local last = ladder[#ladder]
        assert.is_true(last.ante > 0 and ladder[1].ante == 0)
        local final_stack = WORLD.field * WORLD.starting_stack / SEATS
        assert.is_true(final_stack / last.big_blind <= 16)
    end)

    it("give a 2,000 player field a playable number of levels", function()
        assert.is_true(#blinds.ladder(WORLD) <= 35)
        assert.are.equal(300, payouts.places(WORLD))
    end)
end)
