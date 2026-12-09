local i18n = {}

local FALLBACK = "en"
local PREFIXES = { "hand", "engine", "ai", "coach", "stats", "career", "ui" }

local function load_language(lang)
    local merged = {}
    for _, prefix in ipairs(PREFIXES) do
        local ok, strings = pcall(require, "poker/i18n/" .. lang .. "/" .. prefix)
        if ok and type(strings) == "table" then
            for key, value in pairs(strings) do
                merged[key] = value
            end
        end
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
    local strings = load_language(lang)
    local fallback = lang == FALLBACK and strings or load_language(FALLBACK)
    extra = extra or {}
    return function(key, params)
        local text = extra[key] or strings[key] or fallback[key] or key
        return interpolate(text, params)
    end
end

function i18n.language_from(setting)
    if type(setting) == "string" and setting:sub(1, 2) == "es" then
        return "es"
    end
    return FALLBACK
end

return i18n
