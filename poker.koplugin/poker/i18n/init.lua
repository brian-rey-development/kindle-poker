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

i18n.GAME_LANGUAGE = "es"
i18n.FALLBACK_LANGUAGE = "en"

local SUPPORTED = { es = true, en = true }
local SPANISH_CODE = "^es[^%a]"

local function is_spanish(code)
    if type(code) ~= "string" then return false end
    local lowered = code:lower()
    return lowered == "es" or lowered:find(SPANISH_CODE) ~= nil
end

-- preference is "auto", "es" or "en". Anything else counts as "auto", which follows the language KOReader uses.
function i18n.resolve(preference, koreader_language)
    if SUPPORTED[preference] then return preference end
    return is_spanish(koreader_language) and "es" or i18n.FALLBACK_LANGUAGE
end

return i18n
