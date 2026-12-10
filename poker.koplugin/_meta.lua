local language_code = require("poker/i18n/language_code")

local function is_spanish()
    local settings = rawget(_G, "G_reader_settings")
    return language_code.is_spanish(settings and settings:readSetting("language"))
end

local TEXTS = {
    description = {
        [language_code.SPANISH] = "Texas Hold'em sin conexión, con carrera, 100 rivales y entrenador.",
        [language_code.ENGLISH] = "Offline Texas Hold'em with a career, 100 rivals and a coach.",
    },
}

local function pick(texts)
    return texts[is_spanish() and language_code.SPANISH or language_code.ENGLISH]
end

return {
    fullname = "Poker",
    description = pick(TEXTS.description),
    version = "0.1.0",
}
