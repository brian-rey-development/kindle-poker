-- Stand-ins for the AI lane. Each one steps aside as soon as the real module can be loaded.
local combos = require("poker/core/combos")

local ai_fallbacks = {}

local PROFILES = {
    rock = { id = "rock", vpip = 0.15, pfr = 0.12, three_bet = 0.03, aggression = 0.4, bluff = 0.05,
        cbet = 0.6, call_down = 0.2, fold_to_pressure = 0.75, tilt = 0.1 },
    tag = { id = "tag", vpip = 0.22, pfr = 0.18, three_bet = 0.06, aggression = 0.65, bluff = 0.2,
        cbet = 0.7, call_down = 0.3, fold_to_pressure = 0.55, tilt = 0.1 },
    lag = { id = "lag", vpip = 0.35, pfr = 0.28, three_bet = 0.1, aggression = 0.8, bluff = 0.35,
        cbet = 0.75, call_down = 0.4, fold_to_pressure = 0.4, tilt = 0.2 },
    station = { id = "station", vpip = 0.5, pfr = 0.08, three_bet = 0.02, aggression = 0.2, bluff = 0.05,
        cbet = 0.3, call_down = 0.85, fold_to_pressure = 0.15, tilt = 0.1 },
    maniac = { id = "maniac", vpip = 0.7, pfr = 0.5, three_bet = 0.2, aggression = 0.95, bluff = 0.6,
        cbet = 0.9, call_down = 0.5, fold_to_pressure = 0.2, tilt = 0.4 },
}

local function copy(source)
    local out = {}
    for k, v in pairs(source) do
        out[k] = v
    end
    return out
end

local function clamp01(value)
    return math.max(0, math.min(1, value))
end

local function profiles_stub()
    return {
        get = function(id)
            return PROFILES[id] and copy(PROFILES[id])
        end,
        list = function()
            return { PROFILES.rock, PROFILES.tag, PROFILES.lag, PROFILES.station, PROFILES.maniac }
        end,
    }
end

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
            local profile = copy(PROFILES[character.profile_id])
            for key, delta in pairs(character.tweaks) do
                profile[key] = clamp01(profile[key] + delta)
            end
            return profile
        end,
    }
end

local STUBS = {
    ["poker/ai/profiles"] = profiles_stub,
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
