local characters = require("poker/ai/data/characters")
local overlay = require("poker/core/overlay")
local profiles = require("poker/ai/profiles")

local library = {}

local by_id, by_venue = {}, {}
local resolved = {}
local TRANSLATIONS = { en = overlay.optional("poker/ai/data/characters_en") }

local function index_characters()
    for _, character in ipairs(characters) do
        by_id[character.id] = character
        for _, venue_id in ipairs(character.venues) do
            by_venue[venue_id] = by_venue[venue_id] or {}
            table.insert(by_venue[venue_id], character)
        end
    end
end

-- lang picks the text a screen shows. A language with no translation file gets the base data.
function library.all(lang)
    return overlay.apply_all(characters, TRANSLATIONS[lang])
end

function library.get(id, lang)
    return overlay.apply(by_id[id], TRANSLATIONS[lang])
end

function library.for_venue(venue_id, lang)
    local out = {}
    for i, character in ipairs(by_venue[venue_id] or {}) do
        out[i] = character
    end
    return overlay.apply_all(out, TRANSLATIONS[lang])
end

function library.profile_for(character)
    local profile = resolved[character.id]
    if not profile then
        profile = profiles.apply(profiles.get(character.profile_id), character.tweaks)
        resolved[character.id] = profile
    end
    return profile
end

index_characters()

return library
