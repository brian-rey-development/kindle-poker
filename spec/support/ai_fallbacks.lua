-- Stand-ins for the AI lane. Each one steps aside as soon as the real module can be loaded.
local combos = require("poker/core/combos")

local ai_fallbacks = {}

local function blocked_cards(view)
    local blocked = {}
    for _, list in ipairs({ view.hole, view.board }) do
        for _, card in ipairs(list) do
            blocked[card] = true
        end
    end
    return blocked
end

local function ranges_stub()
    return {
        estimate = function(view)
            local blocked, range = blocked_cards(view), {}
            for index = 1, combos.COUNT do
                local c1, c2 = combos.cards(index)
                if not blocked[c1] and not blocked[c2] then
                    range[index] = 1
                end
            end
            return range
        end,
    }
end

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
    ["poker/ai/ranges"] = ranges_stub,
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
