local characters = require("poker/ai/data/characters")
local venues = require("poker/career/data/venues")

local MIN_COUNT = 100
local MAX_TWEAK = 0.15
local EPSILON = 1e-9
local MIN_AGE, MAX_AGE = 18, 99
local MAX_BIO_CHARS = 320
local MAX_CASH_SPAN = 4
local MIN_PRO_CASH, MAX_PRO_CASH = 3, 5
local MIN_HARD_PROS = 8
local MIN_BIG_TOURNAMENTS = 2
local FIRST_PRO_CASH = "riviera_club"
local BIG_TOURNAMENTS = { european_open = true, world_championship = true, montecarlo_high_roller = true,
    pacific_super_high_roller = true }
local TOP_FOUR = { "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room" }
local MIN_TOP_PROS, MIN_TOP_WHALES, MIN_TOP_TAGS = 2, 3, 1
local MIN_CASH_POOL, MIN_TOURNAMENT_POOL = 8, 12
local MIX_TOLERANCE = 2
local DIFFICULTY_CHECKPOINTS = { "home_game", "central_club", "fremont_room", "riviera_club", "atlantic_room",
    "mayfair_private" }

-- ai/profiles.lua does not expose its ids yet, so the ten base profiles and their target mix are listed here.
local PROFILE_TARGETS = {
    rock = 10, nit = 10, tag = 14, lag = 10, station = 12, whale = 10, maniac = 8, trapper = 8, tilter = 8,
    pro = 10,
}
local TWEAK_KEYS = {
    vpip = true, pfr = true, three_bet = true, aggression = true, bluff = true,
    cbet = true, call_down = true, fold_to_pressure = true, tilt = true,
}
local DIFFICULTY_SCORE = { easy = 1, normal = 2, hard = 3 }
local EM_DASH = "\226\128\148"

local function utf8_length(text)
    return #text:gsub("[\128-\191]", "")
end

local function cash_ladder()
    local index, n = {}, 0
    for _, v in ipairs(venues) do
        if v.kind == "cash" then
            n = n + 1
            index[v.id] = n
        end
    end
    return index
end

local function plays_at(c, venue_id)
    for _, id in ipairs(c.venues) do
        if id == venue_id then
            return true
        end
    end
    return false
end

local function members(venue_id)
    local out = {}
    for _, c in ipairs(characters) do
        if plays_at(c, venue_id) then
            out[#out + 1] = c
        end
    end
    return out
end

local function mean_difficulty(venue_id)
    local total, pool = 0, members(venue_id)
    for _, c in ipairs(pool) do
        total = total + DIFFICULTY_SCORE[c.difficulty]
    end
    return total / #pool
end

local function cash_positions(c, ladder)
    local out = {}
    for _, id in ipairs(c.venues) do
        if ladder[id] then
            out[#out + 1] = ladder[id]
        end
    end
    table.sort(out)
    return out
end

local function count_profile(pool, profile)
    local n = 0
    for _, c in ipairs(pool) do
        n = n + (c.profile_id == profile and 1 or 0)
    end
    return n
end

describe("characters", function()
    it("has at least 100 characters with sequential ids", function()
        assert.is_true(#characters >= MIN_COUNT)
        for i, c in ipairs(characters) do
            assert.are.equal(string.format("ch_%03d", i), c.id)
        end
    end)

    it("never repeats a name", function()
        local names = {}
        for _, c in ipairs(characters) do
            assert.is_nil(names[c.name], "duplicate name " .. c.name)
            names[c.name] = true
        end
    end)

    it("fills every text and age field with sane values", function()
        for _, c in ipairs(characters) do
            for _, field in ipairs({ "name", "nickname", "origin", "bio" }) do
                assert.is_true(type(c[field]) == "string" and #c[field] > 0, c.id .. " " .. field)
            end
            assert.is_true(math.floor(c.age) == c.age, c.id .. " age must be an integer")
            assert.is_true(c.age >= MIN_AGE and c.age <= MAX_AGE, c.id .. " age " .. c.age)
        end
    end)

    it("keeps every bio within the length budget and free of em dashes", function()
        for _, c in ipairs(characters) do
            assert.is_true(utf8_length(c.bio) <= MAX_BIO_CHARS, c.id .. " bio is too long")
            assert.is_nil(c.bio:find(EM_DASH, 1, true), c.id .. " bio has an em dash")
        end
    end)

    it("uses only the ten base profiles, close to the planned mix, and known difficulties", function()
        for profile, expected in pairs(PROFILE_TARGETS) do
            local actual = count_profile(characters, profile)
            assert.is_true(math.abs(actual - expected) <= MIX_TOLERANCE, profile .. " count " .. actual)
        end
        for _, c in ipairs(characters) do
            assert.is_true(PROFILE_TARGETS[c.profile_id] ~= nil, c.id .. " profile " .. tostring(c.profile_id))
            assert.is_true(DIFFICULTY_SCORE[c.difficulty] ~= nil, c.id .. " difficulty")
        end
    end)

    it("only tweaks Profile keys by small signed deltas", function()
        for _, c in ipairs(characters) do
            local keys = 0
            for key, delta in pairs(c.tweaks) do
                keys = keys + 1
                assert.is_true(TWEAK_KEYS[key] == true, c.id .. " unknown tweak " .. tostring(key))
                assert.is_true(type(delta) == "number", c.id .. " tweak " .. key)
                assert.is_true(math.abs(delta) <= MAX_TWEAK + EPSILON, c.id .. " tweak " .. key .. " too large")
                assert.is_true(delta ~= 0, c.id .. " tweak " .. key .. " is a no-op")
            end
            assert.is_true(keys >= 1, c.id .. " needs at least one tweak")
        end
    end)

    it("places every character only in venues that exist, with no repeats", function()
        local known = {}
        for _, v in ipairs(venues) do
            known[v.id] = true
        end
        for _, c in ipairs(characters) do
            assert.is_true(#c.venues >= 1, c.id .. " frequents no venue")
            local seen = {}
            for _, id in ipairs(c.venues) do
                assert.is_true(known[id] == true, c.id .. " unknown venue " .. tostring(id))
                assert.is_nil(seen[id], c.id .. " lists " .. id .. " twice")
                seen[id] = true
            end
        end
    end)

    it("seats at least 8 characters at each cash venue and 12 at each tournament", function()
        for _, v in ipairs(venues) do
            local minimum = v.kind == "cash" and MIN_CASH_POOL or MIN_TOURNAMENT_POOL
            assert.is_true(#members(v.id) >= minimum, v.id .. " has too few characters")
        end
    end)

    it("keeps each character within a plausible band of the cash ladder", function()
        local ladder = cash_ladder()
        for _, c in ipairs(characters) do
            local positions = cash_positions(c, ladder)
            assert.is_true(#positions >= 1, c.id .. " plays no cash game")
            assert.is_true(positions[#positions] - positions[1] <= MAX_CASH_SPAN, c.id .. " spans too many stakes")
        end
    end)

    it("keeps pros at three to five consecutive high cash venues plus the big tournaments", function()
        local ladder = cash_ladder()
        local first = ladder[FIRST_PRO_CASH]
        for _, c in ipairs(characters) do
            if c.profile_id == "pro" then
                local positions = cash_positions(c, ladder)
                local n = #positions
                assert.is_true(n >= MIN_PRO_CASH and n <= MAX_PRO_CASH, c.id .. " pro cash venue count " .. n)
                assert.is_true(positions[1] >= first, c.id .. " pro plays too low")
                assert.are.equal(n - 1, positions[n] - positions[1], c.id .. " pro cash venues are not consecutive")
                local big = 0
                for _, id in ipairs(c.venues) do
                    big = big + (BIG_TOURNAMENTS[id] and 1 or 0)
                end
                assert.is_true(big >= MIN_BIG_TOURNAMENTS, c.id .. " pro plays too few big tournaments")
            end
        end
    end)

    it("makes most pros hard", function()
        local hard = 0
        for _, c in ipairs(characters) do
            hard = hard + ((c.profile_id == "pro" and c.difficulty == "hard") and 1 or 0)
        end
        assert.is_true(hard >= MIN_HARD_PROS, "only " .. hard .. " hard pros")
    end)

    it("keeps hard characters out of the home game and fills the top four with pros, whales and tags", function()
        for _, c in ipairs(members("home_game")) do
            assert.is_false(c.difficulty == "hard", c.id .. " is a hard home game regular")
        end
        for _, id in ipairs(TOP_FOUR) do
            local pool = members(id)
            assert.is_true(count_profile(pool, "pro") >= MIN_TOP_PROS, id .. " lacks pros")
            assert.is_true(count_profile(pool, "whale") >= MIN_TOP_WHALES, id .. " lacks whales")
            assert.is_true(count_profile(pool, "tag") >= MIN_TOP_TAGS, id .. " lacks tags")
            for _, c in ipairs(pool) do
                assert.is_false(c.difficulty == "easy", c.id .. " is an easy high roller at " .. id)
            end
        end
    end)

    it("raises the average difficulty along the cash ladder", function()
        for i = 2, #DIFFICULTY_CHECKPOINTS do
            local prev, current = DIFFICULTY_CHECKPOINTS[i - 1], DIFFICULTY_CHECKPOINTS[i]
            assert.is_true(mean_difficulty(prev) < mean_difficulty(current), current .. " must be harder than " .. prev)
        end
    end)
end)
