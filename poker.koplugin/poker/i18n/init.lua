local i18n = {}

local PREFIXES = { "hand", "ai", "coach", "ui" }

local function load_strings(lang)
    local merged = {}
    for _, prefix in ipairs(PREFIXES) do
        local strings = require("poker/i18n/" .. lang .. "/" .. prefix)
        for key, value in pairs(strings) do merged[key] = value end
    end
    return merged
end

local function interpolate(text, params)
    return (text:gsub("{(%w+)}", function(name)
        local value = params and params[name]
        return value ~= nil and tostring(value) or "{" .. name .. "}"
    end))
end

function i18n.new(lang, extra)
    local strings = load_strings(lang)
    extra = extra or {}
    return function(key, params)
        return interpolate(extra[key] or strings[key] or key, params)
    end
end

i18n.GAME_LANGUAGE = "es"

return i18n
