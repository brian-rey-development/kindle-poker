-- Stand-ins for the AI lane. Each one steps aside as soon as the real module can be loaded.
local ai_fallbacks = {}

local function venues_of(data, venue_id)
    local out = {}
    for _, character in ipairs(data) do
        for _, venue in ipairs(character.venues) do
            if venue == venue_id then
                out[#out + 1] = character
            end
        end
    end
    return out
end

local function library_stub()
    local data = require("poker/ai/data/characters")
    local by_id = {}
    for _, character in ipairs(data) do
        by_id[character.id] = character
    end
    return {
        all = function()
            return data
        end,
        get = function(id)
            return by_id[id]
        end,
        for_venue = function(venue_id)
            return venues_of(data, venue_id)
        end,
        profile_for = function(character)
            local profiles = require("poker/ai/profiles")
            return profiles.apply(profiles.get(character.profile_id), character.tweaks)
        end,
    }
end

local STUBS = {
    ["poker/ai/library"] = library_stub,
}

function ai_fallbacks.install()
    for path, factory in pairs(STUBS) do
        local ok, err = pcall(require, path)
        if not ok then
            assert(tostring(err):find("not found", 1, true), err)
            package.preload[path] = factory
        end
    end
end

return ai_fallbacks
