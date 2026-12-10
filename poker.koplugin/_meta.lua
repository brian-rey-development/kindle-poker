local SPANISH, ENGLISH = "es", "en"

local TEXTS = {
    description = {
        [SPANISH] = "Texas Hold'em sin conexión, con carrera, 100 rivales y entrenador.",
        [ENGLISH] = "Offline Texas Hold'em with a career, 100 rivals and a coach.",
    },
}

-- Repeats i18n/language_code, because plugin managers dofile this file without the plugin on package.path.
local function is_spanish(code)
    if type(code) ~= "string" then return false end
    local lowered = code:lower()
    return lowered == SPANISH or lowered:find("^" .. SPANISH .. "[^%a]") ~= nil
end

local function pick(texts)
    local settings = rawget(_G, "G_reader_settings")
    return texts[is_spanish(settings and settings:readSetting("language")) and SPANISH or ENGLISH]
end

return {
    fullname = "Poker",
    description = pick(TEXTS.description),
    version = "0.1.0",
}
