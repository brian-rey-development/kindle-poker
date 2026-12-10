local characters = require("poker/ai/data/characters")
local profiles = require("poker/ai/profiles")
local venues = require("poker/career/data/venues")

local MIN_COUNT = 100
local MAX_TWEAK = 0.15
local EPSILON = 1e-9
local MIN_AGE, MAX_AGE = 19, 78
local MAX_BIO_CHARS = 180
local MAX_LADDER_SPAN = 3
local MIN_PER_PROFILE, MAX_PER_PROFILE = 5, 25
local PROFILES, TWEAK_KEYS = {}, {}
for _, id in ipairs(profiles.ids()) do
    PROFILES[id] = true
end
for _, field in ipairs(profiles.fields()) do
    TWEAK_KEYS[field] = true
end
local DIFFICULTY_SCORE = { easy = 1, normal = 2, hard = 3 }

local function utf8_length(text)
    return #text:gsub("[\128-\191]", "")
end

local function count_matches(text, pattern)
    local _, n = text:gsub(pattern, "")
    return n
end

local function ladder_index()
    local sorted = {}
    for _, v in ipairs(venues) do
        sorted[#sorted + 1] = v
    end
    table.sort(sorted, function(a, b) return a.unlock_bankroll < b.unlock_bankroll end)
    local index = {}
    for i, v in ipairs(sorted) do
        index[v.id] = i
    end
    return index
end

local function mean_difficulty(venue_id)
    local total, n = 0, 0
    for _, c in ipairs(characters) do
        for _, id in ipairs(c.venues) do
            if id == venue_id then
                total = total + DIFFICULTY_SCORE[c.difficulty]
                n = n + 1
            end
        end
    end
    return total / n
end

describe("characters", function()
    it("has at least 100 characters with sequential ids", function()
        assert.is_true(#characters >= MIN_COUNT)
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

    it("writes each bio as two sentences within the length budget", function()
        for _, c in ipairs(characters) do
            assert.are.equal(2, count_matches(c.bio, "[%.%?!]"), c.id .. " needs two sentences")
            assert.is_true(c.bio:sub(-1) == ".", c.id .. " bio must end with a period")
            assert.is_true(utf8_length(c.bio) <= MAX_BIO_CHARS, c.id .. " bio is too long")
            assert.is_nil(c.bio:find("\226\128\148"), c.id .. " bio has an em dash")
            assert.is_nil(c.bio:find(":", 1, true), c.id .. " bio has a colon")
        end
    end)

    it("uses only known base profiles and difficulties", function()
        for _, c in ipairs(characters) do
            assert.is_true(PROFILES[c.profile_id] == true, c.id .. " profile " .. tostring(c.profile_id))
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

    it("keeps the base profile mix balanced", function()
        local counts = {}
        for _, c in ipairs(characters) do
            counts[c.profile_id] = (counts[c.profile_id] or 0) + 1
        end
        for profile, count in pairs(counts) do
            assert.is_true(count >= MIN_PER_PROFILE, profile .. " is under-represented")
            assert.is_true(count <= MAX_PER_PROFILE, profile .. " is over-represented")
        end
    end)

    it("places every character only in venues that exist", function()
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

    it("keeps each character within a plausible band of the stakes ladder", function()
        local index = ladder_index()
        for _, c in ipairs(characters) do
            local low, high = math.huge, 0
            for _, id in ipairs(c.venues) do
                low, high = math.min(low, index[id]), math.max(high, index[id])
            end
            assert.is_true(high - low <= MAX_LADDER_SPAN, c.id .. " spans too many stakes")
        end
    end)

    it("makes the bar friendlier and the top tables harder", function()
        for _, c in ipairs(characters) do
            for _, id in ipairs(c.venues) do
                assert.is_false(id == "bar" and c.difficulty == "hard", c.id .. " is a hard bar regular")
                local top = id == "mesa_alta" or id == "privada"
                assert.is_false(top and c.difficulty == "easy", c.id .. " is an easy high roller")
            end
        end
        assert.is_true(mean_difficulty("bar") < mean_difficulty("casino_2_5"))
        assert.is_true(mean_difficulty("casino_2_5") < mean_difficulty("mesa_alta"))
    end)
end)
