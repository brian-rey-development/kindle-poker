local venues = require("poker/career/venues").all()
local characters = require("poker/ai/data/characters")

local STARTING_BANKROLL = 20000
local MIN_SEATS, MAX_SEATS = 2, 6
local CASH_COUNT, TOURNAMENT_COUNT = 14, 6
local MIN_CASH_BUY_IN_BB, MIN_MAX_BUY_IN_BB, MAX_MAX_BUY_IN_BB = 40, 100, 250
local MIN_UNLOCK_BUFFER = 1.5
local MIN_TOURNAMENT_STACK_BB, MAX_TOURNAMENT_STACK_BB = 30, 300
local MIN_TOURNAMENT_STACK, MAX_TOURNAMENT_STACK = 20000, 50000
local MIN_FEE_SHARE, MAX_FEE_SHARE = 0.05, 0.10
local MAX_RAKE_PERCENT, MAX_RAKE_CAP_BB = 10, 3
local MIN_PAID_FRACTION, MAX_PAID_FRACTION = 0.1, 0.25
local EPSILON = 1e-9
local MIN_INTRO_LINES, MAX_INTRO_LINES = 2, 3
local MIN_CASH_POOL, MIN_TOURNAMENT_POOL = 8, 12

local STAGES = { "recreational", "local_regular", "professional", "international", "high_stakes", "elite" }
-- Lower bound of each stage in cents, so a bankroll maps to the highest stage it reaches.
local STAGE_FLOOR = {
    recreational = 0, local_regular = 200000, professional = 1500000,
    international = 10000000, high_stakes = 50000000, elite = 300000000,
}
local FIELDS = {
    sunday_deepstack = 36, casino_championship = 120, european_open = 400,
    world_championship = 2000, montecarlo_high_roller = 100, pacific_super_high_roller = 48,
}
local ENTRIES = {
    sunday_deepstack = 10000, casino_championship = 50000, european_open = 150000,
    world_championship = 1000000, montecarlo_high_roller = 2500000, pacific_super_high_roller = 10000000,
}

local function is_cents(n)
    return type(n) == "number" and n == math.floor(n) and n >= 0
end

local function of_kind(kind)
    local out = {}
    for _, v in ipairs(venues) do
        if v.kind == kind then
            out[#out + 1] = v
        end
    end
    return out
end

local function stage_of(unlock)
    local found
    for _, stage in ipairs(STAGES) do
        if unlock >= STAGE_FLOOR[stage] then
            found = stage
        end
    end
    return found
end

local function count_lines(text)
    local _, breaks = text:gsub("\n", "")
    return breaks + 1
end

local function pool_size(venue_id)
    local pool = 0
    for _, c in ipairs(characters) do
        for _, id in ipairs(c.venues) do
            pool = pool + (id == venue_id and 1 or 0)
        end
    end
    return pool
end

describe("venues", function()
    it("has 14 cash venues and 6 tournaments with unique ids, names and a complete shape", function()
        local ids, names = {}, {}
        for _, v in ipairs(venues) do
            assert.is_nil(ids[v.id], "duplicate id " .. v.id)
            assert.is_nil(names[v.name], "duplicate name " .. v.name)
            ids[v.id], names[v.name] = true, true
            assert.is_true(v.kind == "cash" or v.kind == "tournament", v.id .. " kind")
            assert.is_true(v.seats >= MIN_SEATS and v.seats <= MAX_SEATS and math.floor(v.seats) == v.seats, v.id)
        end
        assert.are.equal(CASH_COUNT, #of_kind("cash"))
        assert.are.equal(TOURNAMENT_COUNT, #of_kind("tournament"))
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

    it("lists venues by strictly rising unlock bankroll, starting free at home", function()
        assert.are.equal("home_game", venues[1].id)
        assert.are.equal(0, venues[1].unlock_bankroll)
        assert.is_true(venues[1].buy_in.min <= STARTING_BANKROLL)
        for i = 2, #venues do
            assert.is_true(venues[i].unlock_bankroll > venues[i - 1].unlock_bankroll, venues[i].id)
        end
    end)

    it("raises blinds, buy-ins and unlocks at every step of the cash ladder", function()
        local cash = of_kind("cash")
        for i = 2, #cash do
            local prev, v = cash[i - 1], cash[i]
            assert.is_true(v.big_blind > prev.big_blind, v.id .. " big blind must exceed " .. prev.id)
            assert.is_true(v.small_blind >= prev.small_blind, v.id .. " small blind must not drop")
            assert.is_true(v.buy_in.max > prev.buy_in.max, v.id .. " buy-in must exceed " .. prev.id)
            assert.is_true(v.unlock_bankroll > prev.unlock_bankroll, v.id .. " unlock must exceed " .. prev.id)
        end
    end)

    it("sizes cash buy-ins from 40 big blinds up to between 100 and 250", function()
        for _, v in ipairs(of_kind("cash")) do
            assert.are.equal(MIN_CASH_BUY_IN_BB * v.big_blind, v.buy_in.min, v.id .. " min buy-in")
            assert.is_true(v.buy_in.max >= MIN_MAX_BUY_IN_BB * v.big_blind, v.id .. " max buy-in too shallow")
            assert.is_true(v.buy_in.max <= MAX_MAX_BUY_IN_BB * v.big_blind, v.id .. " max buy-in too deep")
            assert.is_true(v.buy_in.max >= v.buy_in.min * 2, v.id .. " buy-in range too narrow")
        end
    end)

    it("requires a bankroll that covers the biggest buy-in with a safety margin", function()
        for i = 2, #venues do
            local v = venues[i]
            assert.is_true(v.unlock_bankroll >= v.buy_in.max * MIN_UNLOCK_BUFFER - EPSILON, v.id .. " unlock too low")
        end
    end)

    it("assigns the stage that matches the unlock bankroll", function()
        for _, v in ipairs(venues) do
            assert.are.equal(stage_of(v.unlock_bankroll), v.stage, v.id .. " stage")
        end
        local seen = {}
        for _, v in ipairs(venues) do
            seen[v.stage] = true
        end
        for _, stage in ipairs(STAGES) do
            assert.is_true(seen[stage] == true, "no venue in stage " .. stage)
        end
    end)

    it("keeps home games and private rooms rake free and caps casino rake at a few big blinds", function()
        for _, v in ipairs(of_kind("cash")) do
            if v.id == "home_game" or v.id:find("private", 1, true) then
                assert.is_nil(v.rake, v.id .. " must not charge rake")
            end
            if v.rake then
                assert.is_true(v.rake.percent > 0 and v.rake.percent <= MAX_RAKE_PERCENT, v.id .. " rake percent")
                assert.is_true(v.rake.cap >= v.big_blind, v.id .. " rake cap below one big blind")
                assert.is_true(v.rake.cap <= MAX_RAKE_CAP_BB * v.big_blind, v.id .. " rake cap too high")
            end
        end
        for _, v in ipairs(of_kind("tournament")) do
            assert.is_nil(v.rake, v.id .. " tournaments take a fee, not rake")
        end
    end)

    it("defines every tournament with its entry, fee, field, stack and payout shape", function()
        for _, v in ipairs(of_kind("tournament")) do
            assert.are.equal(ENTRIES[v.id], v.buy_in.min, v.id .. " entry")
            assert.are.equal(v.buy_in.min, v.buy_in.max, v.id .. " has a single price")
            assert.are.equal(FIELDS[v.id], v.field, v.id .. " field")
            local share = v.fee / v.buy_in.min
            assert.is_true(share >= MIN_FEE_SHARE - EPSILON and share <= MAX_FEE_SHARE + EPSILON, v.id .. " fee")
            assert.is_true(v.starting_stack >= MIN_TOURNAMENT_STACK and v.starting_stack <= MAX_TOURNAMENT_STACK)
            assert.is_true(v.starting_stack >= MIN_TOURNAMENT_STACK_BB * v.big_blind, v.id .. " stack too short")
            assert.is_true(v.starting_stack <= MAX_TOURNAMENT_STACK_BB * v.big_blind, v.id .. " stack too deep")
            local paid = math.floor(v.field * v.paid_fraction)
            assert.is_true(v.paid_fraction >= MIN_PAID_FRACTION and v.paid_fraction <= MAX_PAID_FRACTION, v.id)
            assert.is_true(paid > v.seats, v.id .. " must pay before the final table")
            assert.is_true(v.field > v.seats and v.seats == MAX_SEATS, v.id .. " table size")
        end
    end)

    it("has enough characters at every venue to fill the table with variety", function()
        for _, v in ipairs(venues) do
            local minimum = v.kind == "cash" and MIN_CASH_POOL or MIN_TOURNAMENT_POOL
            assert.is_true(pool_size(v.id) >= minimum, v.id .. " has too few characters")
        end
    end)

    it("asks for more reputation higher up the ladder, so the ladder stays reachable in order", function()
        local previous = 0
        for _, v in ipairs(venues) do
            local needed = v.reputation or 0
            if v.reputation then
                assert.is_true(needed >= previous, v.id .. " asks for less reputation than a lower venue")
                previous = needed
            end
        end
        assert.is_true(previous > 0)
    end)

    it("runs every tournament on one weekday, and keeps cash tables open every day", function()
        for _, v in ipairs(venues) do
            if v.kind == "tournament" then
                assert.is_true(v.weekday >= 1 and v.weekday <= 7, v.id .. " weekday")
            else
                assert.is_nil(v.weekday, v.id .. " is a cash table")
            end
        end
    end)

    it("makes a private game by invitation and puts a regular with a long history at its table", function()
        local invited = {}
        for _, v in ipairs(venues) do
            if v.invitation then invited[#invited + 1] = v.id end
        end
        assert.are.same({ "westbourne_private", "mayfair_private" }, invited)
        for _, id in ipairs(invited) do assert.is_true(pool_size(id) >= MIN_TOURNAMENT_POOL / 2, id) end
    end)

    it("starts the first venue of each stage at its own floor", function()
        for _, stage in ipairs(STAGES) do
            local first
            for _, v in ipairs(venues) do
                if v.stage == stage and not first then first = v end
            end
            assert.are.equal(stage, stage_of(first.unlock_bankroll), first.id)
        end
    end)
end)
