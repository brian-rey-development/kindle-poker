local characters = require("poker/ai/data/characters")
local overlay = require("poker/core/overlay")
local profiles = require("poker/ai/profiles")

local library = {}

local resolved = {}

local function indexed(list)
    local by_id, by_venue = {}, {}
    for _, character in ipairs(list) do
        by_id[character.id] = character
        for _, venue_id in ipairs(character.venues) do
            by_venue[venue_id] = by_venue[venue_id] or {}
            table.insert(by_venue[venue_id], character)
        end
    end
    return { all = list, by_id = by_id, by_venue = by_venue }
end

local LOCALIZED = {
    es = indexed(overlay.apply_all(characters, require("poker/ai/data/characters_es"))),
    en = indexed(overlay.apply_all(characters, require("poker/ai/data/characters_en"))),
}

function library.all(lang)
    return overlay.pick(LOCALIZED, lang).all
end

function library.get(id, lang)
    return overlay.pick(LOCALIZED, lang).by_id[id]
end

function library.for_venue(venue_id, lang)
    local out = {}
    for i, character in ipairs(overlay.pick(LOCALIZED, lang).by_venue[venue_id] or {}) do
        out[i] = character
    end
    return out
end

function library.profile_for(character)
    local profile = resolved[character.id]
    if not profile then
        profile = profiles.apply(profiles.get(character.profile_id), character.tweaks)
        resolved[character.id] = profile
    end
    return profile
end

return library
