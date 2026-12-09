local characters = require("poker/ai/data/characters")
local profiles = require("poker/ai/profiles")

local library = {}

local by_id, by_venue = {}, {}
local resolved = setmetatable({}, { __mode = "k" })

local function index_characters()
    for _, character in ipairs(characters) do
        by_id[character.id] = character
        for _, venue_id in ipairs(character.venues) do
            by_venue[venue_id] = by_venue[venue_id] or {}
            table.insert(by_venue[venue_id], character)
        end
    end
end

function library.all()
    return characters
end

function library.get(id)
    return by_id[id]
end

function library.for_venue(venue_id)
    local out = {}
    for i, character in ipairs(by_venue[venue_id] or {}) do
        out[i] = character
    end
    return out
end

function library.profile_for(character)
    local profile = resolved[character]
    if not profile then
        profile = profiles.apply(profiles.get(character.profile_id), character.tweaks)
        resolved[character] = profile
    end
    return profile
end

index_characters()

return library
