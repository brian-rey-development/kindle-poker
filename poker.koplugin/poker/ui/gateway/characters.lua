local characters = {}

-- Screens get a character as the player can know it. The nickname, the profile and the difficulty
-- stay behind, so no model can show them even by mistake.
function characters.public(character)
    return {
        id = character.id, name = character.name, age = character.age, origin = character.origin,
        bio = character.bio, venues = character.venues,
    }
end

function characters.public_list(list)
    local out = {}
    for index, character in ipairs(list) do out[index] = characters.public(character) end
    return out
end

-- A screen names only a few characters, so each one is resolved the first time it is asked for.
function characters.by_id(library, lang)
    return setmetatable({}, { __index = function(known, id)
        local character = library.get(id, lang)
        if not character then return nil end
        known[id] = characters.public(character)
        return known[id]
    end })
end

return characters
