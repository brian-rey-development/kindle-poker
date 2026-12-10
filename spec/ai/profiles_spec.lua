local library = require("poker/ai/library")
local profiles = require("poker/ai/profiles")
local profile_set = require("support/profile_set")

local FULL_HEAT = 1
local UNIT = 1e-9

local function bounds_of(field)
    local low, high = math.huge, -math.huge
    for _, profile in ipairs(profile_set.list()) do
        low, high = math.min(low, profile[field]), math.max(high, profile[field])
    end
    return low, high
end

describe("profile registry", function()
    it("lists every id once and gives each one the profile that carries it", function()
        local seen = {}
        for _, id in ipairs(profiles.ids()) do
            assert.is_nil(seen[id], id .. " is listed twice")
            seen[id] = true
            assert.are.equal(id, profiles.get(id).id)
        end
        assert.is_nil(profiles.get("unknown"))
    end)

    it("hands out copies of the order so callers cannot reorder the registry", function()
        local ids = profiles.ids()
        ids[1] = "changed"
        assert.are_not.equal("changed", profiles.ids()[1])
    end)

    it("plays a seat without a known profile as the population average inside the range of the real ones", function()
        local unknown = profiles.for_seat(nil)
        assert.are.equal(unknown, profiles.for_seat("nobody"))
        assert.are.equal(profiles.get("tag"), profiles.for_seat("tag"))
        for _, field in ipairs(profile_set.fields()) do
            local low, high = bounds_of(field)
            assert.is_true(unknown[field] >= low - UNIT and unknown[field] <= high + UNIT, field)
        end
        assert.is_true(unknown.vpip > profiles.get("tag").vpip)
        assert.is_true(unknown.vpip < profiles.get("maniac").vpip)
    end)

    it("carries every field of a base profile through a character's profile", function()
        for _, character in ipairs(library.all()) do
            local base, resolved = profiles.get(character.profile_id), library.profile_for(character)
            for _, field in ipairs(profile_set.fields()) do
                local tweak = character.tweaks[field] or 0
                local expected = math.min(1, math.max(0, base[field] + tweak))
                if field == "pfr" then
                    expected = math.min(expected, resolved.vpip)
                end
                assert.is_true(math.abs(resolved[field] - expected) < UNIT, character.id .. " " .. field)
            end
        end
    end)
end)

describe("a hot profile", function()
    it("is the profile itself when the seat is calm", function()
        for _, profile in ipairs(profile_set.list()) do
            assert.are.equal(profile, profiles.tilted(profile, 0))
        end
    end)

    it("plays more hands and bets harder, and folds less to pressure", function()
        local calm = profiles.get("tilter")
        local hot = profiles.tilted(calm, FULL_HEAT)
        assert.is_true(hot.vpip > calm.vpip and hot.pfr > calm.pfr)
        assert.is_true(hot.aggression > calm.aggression and hot.bluff > calm.bluff)
        assert.is_true(hot.fold_to_pressure < calm.fold_to_pressure)
        assert.are.equal(calm.id, hot.id)
    end)

    it("shifts a susceptible profile much more than a steady one, and every profile at least a little", function()
        local function shift(id)
            return profiles.tilted(profiles.get(id), FULL_HEAT).vpip - profiles.get(id).vpip
        end
        assert.is_true(shift("tilter") > 3 * shift("rock"))
        for _, id in ipairs(profiles.ids()) do
            assert.is_true(shift(id) > 0 or profiles.get(id).vpip >= 1, id)
        end
    end)

    it("stays inside 0 to 1", function()
        for _, profile in ipairs(profile_set.list()) do
            local hot = profiles.tilted(profile, FULL_HEAT)
            for _, field in ipairs(profile_set.fields()) do
                assert.is_true(hot[field] >= 0 and hot[field] <= 1, profile.id .. " " .. field)
            end
        end
    end)
end)
