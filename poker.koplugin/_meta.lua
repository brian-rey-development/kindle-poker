local SPANISH_CODE = "^es[^%a]"

local function is_spanish()
    local settings = rawget(_G, "G_reader_settings")
    local code = settings and settings:readSetting("language")
    if type(code) ~= "string" then return false end
    local lowered = code:lower()
    return lowered == "es" or lowered:find(SPANISH_CODE) ~= nil
end

local TEXTS = {
    description = {
        es = "Texas Hold'em sin conexión, con carrera, 100 rivales y entrenador.",
        en = "Offline Texas Hold'em with a career, 100 rivals and a coach.",
    },
}

local function pick(texts)
    return is_spanish() and texts.es or texts.en
end

return {
    fullname = "Poker",
    description = pick(TEXTS.description),
    version = "0.1.0",
}
