local venues = require("poker/career/data/venues")
local characters = require("poker/ai/data/characters")

local STARTING_BANKROLL = 20000
local MIN_SEATS, MAX_SEATS = 2, 6
local MIN_CASH_BUY_IN_BB, MAX_CASH_BUY_IN_BB = 40, 100
local MIN_UNLOCK_BUFFER = 1.5
local MIN_TOURNAMENT_STACK_BB = 30
local EPSILON = 1e-9
local MIN_INTRO_LINES, MAX_INTRO_LINES = 2, 3

local function is_cents(n)
    return type(n) == "number" and n == math.floor(n) and n >= 0
end

local function each_cash(fn)
    for _, v in ipairs(venues) do
        if v.kind == "cash" then
            fn(v)
        end
    end
end

local function each_tournament(fn)
    for _, v in ipairs(venues) do
        if v.kind == "tournament" then
            fn(v)
        end
    end
end

local function count_lines(text)
    local _, breaks = text:gsub("\n", "")
    return breaks + 1
end

describe("venues", function()
    it("has unique ids, names and a complete shape", function()
        local ids, names = {}, {}
        for _, v in ipairs(venues) do
            assert.is_nil(ids[v.id], "duplicate id " .. v.id)
            assert.is_nil(names[v.name], "duplicate name " .. v.name)
            ids[v.id], names[v.name] = true, true
            assert.is_true(v.kind == "cash" or v.kind == "tournament", v.id .. " kind")
            assert.is_true(v.seats >= MIN_SEATS and v.seats <= MAX_SEATS and math.floor(v.seats) == v.seats, v.id)
        end
    end)

    it("writes a two or three line intro with no em dash or colon", function()
        for _, v in ipairs(venues) do
            local lines = count_lines(v.intro)
            assert.is_true(lines >= MIN_INTRO_LINES and lines <= MAX_INTRO_LINES, v.id .. " intro lines")
            assert.is_nil(v.intro:find("\226\128\148"), v.id .. " intro has an em dash")
            assert.is_nil(v.intro:find(":", 1, true), v.id .. " intro has a colon")
        end
    end)

    it("keeps all money as integer cents", function()
        for _, v in ipairs(venues) do
            for _, n in ipairs({ v.small_blind, v.big_blind, v.buy_in.min, v.buy_in.max, v.unlock_bankroll }) do
                assert.is_true(is_cents(n), v.id .. " has a non-integer amount")
            end
            assert.is_true(v.small_blind > 0 and v.big_blind > v.small_blind, v.id .. " blinds")
            if v.rake then
                assert.is_true(is_cents(v.rake.cap) and v.rake.cap > 0, v.id .. " rake cap")
            end
            if v.kind == "tournament" then
                assert.is_true(is_cents(v.fee) and is_cents(v.starting_stack), v.id .. " tournament money")
            end
        end
    end)

    it("unlocks the first venue from the start and the rest in strictly rising order", function()
        assert.are.equal(0, venues[1].unlock_bankroll)
        assert.is_true(venues[1].buy_in.min <= STARTING_BANKROLL)
        for i = 2, #venues do
            assert.is_true(venues[i].unlock_bankroll > venues[i - 1].unlock_bankroll, venues[i].id)
        end
    end)

    it("raises the stakes at every step of the ladder", function()
        for i = 2, #venues do
            local prev, v = venues[i - 1], venues[i]
            assert.is_true(v.buy_in.max > prev.buy_in.max, v.id .. " buy-in must exceed " .. prev.id)
        end
        local cash_blind = 0
        each_cash(function(v)
            assert.is_true(v.big_blind >= cash_blind, v.id .. " cash blinds must not drop")
            cash_blind = v.big_blind
        end)
    end)

    it("sizes cash buy-ins between 40 and 100 big blinds", function()
        each_cash(function(v)
            assert.are.equal(MIN_CASH_BUY_IN_BB * v.big_blind, v.buy_in.min, v.id .. " min buy-in")
            assert.is_true(v.buy_in.max <= MAX_CASH_BUY_IN_BB * v.big_blind, v.id .. " max buy-in")
            assert.is_true(v.buy_in.max >= v.buy_in.min * 2, v.id .. " buy-in range too narrow")
        end)
    end)

    it("requires a bankroll that covers the biggest buy-in with a safety margin", function()
        for i = 2, #venues do
            local v = venues[i]
            assert.is_true(v.unlock_bankroll >= v.buy_in.max * MIN_UNLOCK_BUFFER - EPSILON, v.id .. " unlock too low")
        end
    end)

    it("charges rake only in casino cash games", function()
        each_cash(function(v)
            if v.rake then
                assert.is_true(v.rake.percent > 0 and v.rake.percent <= 10, v.id .. " rake percent")
                assert.is_true(v.rake.cap >= v.big_blind, v.id .. " rake cap below one big blind")
                assert.is_true(v.id:find("casino", 1, true) ~= nil, v.id .. " is not a casino")
            end
        end)
        each_tournament(function(v)
            assert.is_nil(v.rake, v.id .. " tournaments take a fee, not rake")
        end)
    end)

    it("defines tournaments with a fixed buy-in, a fee, a stack and prizes that add up", function()
        local found = 0
        each_tournament(function(v)
            found = found + 1
            assert.are.equal(v.buy_in.min, v.buy_in.max, v.id .. " has a single price")
            assert.is_true(v.fee > 0 and v.fee < v.buy_in.min, v.id .. " fee")
            assert.is_true(v.starting_stack >= MIN_TOURNAMENT_STACK_BB * v.big_blind, v.id .. " stack too short")
            assert.is_true(#v.prizes >= 1 and #v.prizes < v.seats, v.id .. " places paid")
            local sum = 0
            for i, share in ipairs(v.prizes) do
                sum = sum + share
                assert.is_true(share > 0, v.id .. " prize " .. i)
                assert.is_true(i == 1 or share <= v.prizes[i - 1], v.id .. " prizes must not grow")
            end
            assert.is_true(math.abs(sum - 1) < EPSILON, v.id .. " prizes sum to " .. sum)
            local pool = v.seats * (v.buy_in.min - v.fee)
            for i, share in ipairs(v.prizes) do
                local payout = pool * share
                assert.is_true(math.abs(payout - math.floor(payout + 0.5)) < EPSILON, v.id .. " prize " .. i)
            end
        end)
        assert.is_true(found >= 2)
    end)

    it("has enough characters at every venue to fill the table with variety", function()
        for _, v in ipairs(venues) do
            local pool = 0
            for _, c in ipairs(characters) do
                for _, id in ipairs(c.venues) do
                    pool = pool + (id == v.id and 1 or 0)
                end
            end
            assert.is_true(pool >= v.seats - 1, v.id .. " cannot seat the table")
            assert.is_true(pool >= v.seats * 2, v.id .. " would repeat the same rivals too often")
        end
    end)
end)
