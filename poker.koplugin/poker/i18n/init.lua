local language_code = require("poker/i18n/language_code")
local locale = require("poker/i18n/locale")

local i18n = {}

local PREFIXES = { "hand", "coach", "ui" }

i18n.PREFIXES = PREFIXES

local function load_strings(lang)
    local merged = {}
    for _, prefix in ipairs(PREFIXES) do
        local strings = require("poker/i18n/" .. lang .. "/" .. prefix)
        for key, value in pairs(strings) do merged[key] = value end
    end
    return merged
end

local function render(lang, value)
    if type(value) == "table" then return locale.tagged(lang, value) or tostring(value) end
    return tostring(value)
end

local function interpolate(lang, text, params)
    return (text:gsub("{(%w+)}", function(name)
        local value = params and params[name]
        return value ~= nil and render(lang, value) or "{" .. name .. "}"
    end))
end

function i18n.new(lang, extra)
    local strings = load_strings(lang)
    extra = extra or {}
    return function(key, params)
        return interpolate(lang, extra[key] or strings[key] or key, params)
    end
end

i18n.GAME_LANGUAGE = language_code.SPANISH
i18n.FALLBACK_LANGUAGE = language_code.ENGLISH

local SUPPORTED = { [language_code.SPANISH] = true, [language_code.ENGLISH] = true }

-- preference is "auto", "es" or "en". Anything else counts as "auto", which follows the language KOReader uses.
function i18n.resolve(preference, koreader_language)
    if SUPPORTED[preference] then return preference end
    return language_code.is_spanish(koreader_language) and language_code.SPANISH or i18n.FALLBACK_LANGUAGE
end

return i18n
