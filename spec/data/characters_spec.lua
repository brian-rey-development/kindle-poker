local characters = require("poker/ai/data/characters")
local venues = require("poker/career/data/venues")

local COUNT = 120
local MAX_TWEAK = 0.15
local EPSILON = 1e-9
local MIN_AGE, MAX_AGE = 19, 78
local MAX_BIO_CHARS = 180
local MAX_CASH_SPAN, MAX_PRO_CASH_SPAN = 3, 4
local MIN_PRO_CASH, MAX_PRO_CASH = 3, 5
local MIN_HARD_PROS = 9
local FIRST_PRO_CASH = "riviera_club"
local BIG_TOURNAMENTS = { european_open = true, world_championship = true, montecarlo_high_roller = true,
    pacific_super_high_roller = true }
local TOP_FOUR = { "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room" }
local MIN_TOP_PROS, MIN_TOP_WHALES, MIN_TOP_TAGS = 2, 3, 1
local DIFFICULTY_CHECKPOINTS = { "home_game", "central_club", "fremont_room", "riviera_club", "atlantic_room",
    "mayfair_private" }

-- ai/profiles.lua does not expose its ids yet, so the ten base profiles are listed here.
local PROFILE_COUNTS = {
    rock = 12, nit = 12, tag = 16, lag = 12, station = 14, whale = 12, maniac = 10, trapper = 10, tilter = 10,
    pro = 12,
}
local TWEAK_KEYS = {
    vpip = true, pfr = true, three_bet = true, aggression = true, bluff = true,
    cbet = true, call_down = true, fold_to_pressure = true, tilt = true,
}
local DIFFICULTY_SCORE = { easy = 1, normal = 2, hard = 3 }
local STYLE_HINTS = { "poker", "póker", "farol", "agresiv", "apost", "apuest", "blef", "fichas", "all-in" }

local function utf8_length(text)
    return #text:gsub("[\128-\191]", "")
end

local function count_matches(text, pattern)
    local _, n = text:gsub(pattern, "")
    return n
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

local function venue_kinds()
    local kinds = {}
    for _, v in ipairs(venues) do
        kinds[v.id] = v.kind
    end
    return kinds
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

local function cash_span(c, ladder)
    local low, high, n = math.huge, 0, 0
    for _, id in ipairs(c.venues) do
        if ladder[id] then
            low, high, n = math.min(low, ladder[id]), math.max(high, ladder[id]), n + 1
        end
    end
    return n, high - low
end

local function count_profile(pool, profile)
    local n = 0
    for _, c in ipairs(pool) do
        n = n + (c.profile_id == profile and 1 or 0)
    end
    return n
end

describe("characters", function()
    it("has exactly 120 characters with sequential ids", function()
        assert.are.equal(COUNT, #characters)
        for i, c in ipairs(characters) do
            assert.are.equal(string.format("ch_%03d", i), c.id)
        end
    end)

    it("never repeats a name or a nickname", function()
        local names, nicknames = {}, {}
        for _, c in ipairs(characters) do
            assert.is_nil(names[c.name], "duplicate name " .. c.name)
            assert.is_nil(nicknames[c.nickname], "duplicate nickname " .. c.nickname)
            names[c.name], nicknames[c.nickname] = true, true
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

    it("covers the whole age range", function()
        local youngest, oldest = math.huge, 0
        for _, c in ipairs(characters) do
            youngest, oldest = math.min(youngest, c.age), math.max(oldest, c.age)
        end
        assert.are.equal(MIN_AGE, youngest)
        assert.are.equal(MAX_AGE, oldest)
    end)

    it("writes each bio as two sentences within the length budget and with no style hints", function()
        for _, c in ipairs(characters) do
            assert.are.equal(2, count_matches(c.bio, "[%.%?!]"), c.id .. " needs two sentences")
            assert.is_true(c.bio:sub(-1) == ".", c.id .. " bio must end with a period")
            assert.is_true(utf8_length(c.bio) <= MAX_BIO_CHARS, c.id .. " bio is too long")
            assert.is_nil(c.bio:find("\226\128\148"), c.id .. " bio has an em dash")
            assert.is_nil(c.bio:find(":", 1, true), c.id .. " bio has a colon")
            for _, hint in ipairs(STYLE_HINTS) do
                assert.is_nil(c.bio:lower():find(hint, 1, true), c.id .. " bio hints at play with " .. hint)
            end
        end
    end)

    it("uses only the ten base profiles in the planned mix and known difficulties", function()
        local total = 0
        for profile, expected in pairs(PROFILE_COUNTS) do
            assert.are.equal(expected, count_profile(characters, profile), profile .. " count")
            total = total + expected
        end
        assert.are.equal(COUNT, total)
        for _, c in ipairs(characters) do
            assert.is_true(PROFILE_COUNTS[c.profile_id] ~= nil, c.id .. " profile " .. tostring(c.profile_id))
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
            assert.is_true(keys >= 2, c.id .. " needs at least two tweaks to be distinct")
        end
    end)

    it("gives no two characters the same base profile and tweaks", function()
        local seen = {}
        for _, c in ipairs(characters) do
            local keys = {}
            for key, delta in pairs(c.tweaks) do
                keys[#keys + 1] = key .. "=" .. delta
            end
            table.sort(keys)
            local signature = c.profile_id .. "|" .. table.concat(keys, ",")
            assert.is_nil(seen[signature], c.id .. " duplicates " .. tostring(seen[signature]))
            seen[signature] = c.id
        end
    end)

    it("places every character only in venues that exist, with no repeats", function()
        local kinds = venue_kinds()
        for _, c in ipairs(characters) do
            assert.is_true(#c.venues >= 1, c.id .. " frequents no venue")
            local seen = {}
            for _, id in ipairs(c.venues) do
                assert.is_true(kinds[id] ~= nil, c.id .. " unknown venue " .. tostring(id))
                assert.is_nil(seen[id], c.id .. " lists " .. id .. " twice")
                seen[id] = true
            end
        end
    end)

    it("seats at least 8 characters at each cash venue and 12 at each tournament", function()
        for _, v in ipairs(venues) do
            local minimum = v.kind == "cash" and 8 or 12
            assert.is_true(#members(v.id) >= minimum, v.id .. " has too few characters")
        end
    end)

    it("keeps each character within a plausible band of the cash ladder", function()
        local ladder = cash_ladder()
        for _, c in ipairs(characters) do
            local n, span = cash_span(c, ladder)
            local limit = c.profile_id == "pro" and MAX_PRO_CASH_SPAN or MAX_CASH_SPAN
            assert.is_true(span <= limit, c.id .. " spans too many stakes")
            assert.is_true(n >= 1, c.id .. " plays no cash game")
        end
    end)

    it("keeps pros at three to five high cash venues plus the big tournaments", function()
        local ladder = cash_ladder()
        local first = ladder[FIRST_PRO_CASH]
        local pros = 0
        for _, c in ipairs(characters) do
            if c.profile_id == "pro" then
                pros = pros + 1
                local n = cash_span(c, ladder)
                assert.is_true(n >= MIN_PRO_CASH and n <= MAX_PRO_CASH, c.id .. " pro cash venue count " .. n)
                local big = 0
                for _, id in ipairs(c.venues) do
                    assert.is_true(ladder[id] == nil or ladder[id] >= first, c.id .. " pro plays too low at " .. id)
                    big = big + (BIG_TOURNAMENTS[id] and 1 or 0)
                end
                assert.is_true(big >= 2, c.id .. " pro plays too few big tournaments")
            end
        end
        assert.are.equal(PROFILE_COUNTS.pro, pros)
    end)

    it("makes most pros hard and keeps whales and tags out of the easy tier at the top", function()
        local hard = 0
        for _, c in ipairs(characters) do
            hard = hard + ((c.profile_id == "pro" and c.difficulty == "hard") and 1 or 0)
        end
        assert.is_true(hard >= MIN_HARD_PROS, "only " .. hard .. " hard pros")
        for _, id in ipairs(TOP_FOUR) do
            for _, c in ipairs(members(id)) do
                assert.is_false(c.difficulty == "easy", c.id .. " is an easy high roller at " .. id)
            end
        end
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
        end
    end)

    it("raises the average difficulty along the cash ladder", function()
        for i = 2, #DIFFICULTY_CHECKPOINTS do
            local prev, current = DIFFICULTY_CHECKPOINTS[i - 1], DIFFICULTY_CHECKPOINTS[i]
            assert.is_true(mean_difficulty(prev) < mean_difficulty(current), current .. " must be harder than " .. prev)
        end
    end)
end)
