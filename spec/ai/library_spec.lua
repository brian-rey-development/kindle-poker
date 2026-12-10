local combos = require("poker/core/combos")
local library = require("poker/ai/library")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local profile_set = require("support/profile_set")
local action_kinds = require("poker/core/engine/action_kinds")
local RAISE = action_kinds.RAISE

local CHARACTER_COUNT = 100
local PLAYERS = 6
local PROFILE_FIELDS = profile_set.fields()

local function in_unit_range(profile)
    for _, field in ipairs(PROFILE_FIELDS) do
        local value = profile[field]
        if type(value) ~= "number" or value < 0 or value > 1 then
            return false, field
        end
    end
    return true
end

local function opening_share(profile, position)
    local combos_opened = 0
    for class = 1, combos.CLASS_COUNT do
        local choice = preflop.choose(profile, position, PLAYERS, 0, 1, preflop.percentile(class), false)
        if choice == RAISE then
            combos_opened = combos_opened + #combos.class_combos(class)
        end
    end
    return combos_opened / combos.COUNT
end

local function plays_at(character, venue_id)
    for _, id in ipairs(character.venues) do
        if id == venue_id then
            return true
        end
    end
    return false
end

describe("profiles", function()
    it("define every field in 0..1 for every base profile", function()
        for _, profile in ipairs(profile_set.list()) do
            assert.is_true(in_unit_range(profile), profile.id)
        end
    end)

    it("clamp tweaks into 0..1 without touching the base profile", function()
        local tweaked = profiles.apply(profiles.get("maniac"), { vpip = 0.5, bluff = -2 })
        assert.are.equal(1, tweaked.vpip)
        assert.are.equal(0, tweaked.bluff)
        assert.are.equal("maniac", tweaked.id)
        assert.is_true(profiles.get("maniac").vpip < 1)
    end)

    it("open more hands the looser the profile is, and fewer from early position", function()
        local rock, tag = opening_share(profiles.get("rock"), "btn"), opening_share(profiles.get("tag"), "btn")
        local lag, maniac = opening_share(profiles.get("lag"), "btn"), opening_share(profiles.get("maniac"), "btn")
        assert.is_true(rock < tag and tag < lag and lag < maniac)
        assert.is_true(opening_share(profiles.get("tag"), "utg") < tag)
    end)
end)

describe("library", function()
    it("holds the hundred characters and finds them by id", function()
        assert.are.equal(CHARACTER_COUNT, #library.all())
        local first = library.all()[1]
        assert.are.equal(first, library.get(first.id))
        assert.is_nil(library.get("ch_000"))
    end)

    it("keeps maniacs rare at the first tables, so a beginner does not face a raise every hand", function()
        local limits = { home_game = 1, westbury_arms = 2, sunday_deepstack = 1, central_club = 1 }
        for venue_id, limit in pairs(limits) do
            local maniacs = 0
            for _, character in ipairs(library.for_venue(venue_id)) do
                maniacs = maniacs + (character.profile_id == "maniac" and 1 or 0)
            end
            assert.is_true(maniacs <= limit, venue_id .. " has " .. maniacs)
        end
    end)

    it("gives the first two tables mostly different players", function()
        local first, shared = library.for_venue("home_game"), 0
        for _, character in ipairs(first) do
            shared = shared + (plays_at(character, "westbury_arms") and 1 or 0)
        end
        assert.is_true(shared * 2 < #first, shared .. " of " .. #first .. " are the same")
    end)

    it("lists only the characters who play at a venue", function()
        local home = library.for_venue("home_game")
        assert.is_true(#home > 0)
        for _, character in ipairs(home) do
            assert.is_true(plays_at(character, "home_game"), character.id)
        end
        assert.are.same({}, library.for_venue("nowhere"))
    end)

    it("resolves every character to a valid profile that applies their tweaks", function()
        for _, character in ipairs(library.all()) do
            local profile = library.profile_for(character)
            assert.is_true(in_unit_range(profile), character.id)
            assert.are.equal(character.profile_id, profile.id)
        end
        local hugo = library.get("ch_001")
        local expected = profiles.get(hugo.profile_id).vpip + hugo.tweaks.vpip
        assert.is_true(math.abs(library.profile_for(hugo).vpip - expected) < 1e-9)
    end)
end)
