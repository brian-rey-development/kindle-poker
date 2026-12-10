local language_code = require("poker/i18n/language_code")

local settings = {}

local TOGGLES = { "coach", "pause" }
local TOGGLE_PREFIX = "toggle:"
local LANGUAGE_ID = "cycle:language"
local LANGUAGES = { "auto", language_code.SPANISH, language_code.ENGLISH }

function settings.initial()
    return {}
end

local function current_language(data)
    return data.preferences.language or LANGUAGES[1]
end

local function next_language(current)
    for index, code in ipairs(LANGUAGES) do
        if code == current then return LANGUAGES[index % #LANGUAGES + 1] end
    end
    return LANGUAGES[1]
end

local function change_language(state, data)
    if data.table_open then return state end
    return state, { effect = "set_language", value = next_language(current_language(data)) }
end

function settings.press(state, data, id)
    if id == LANGUAGE_ID then return change_language(state, data) end
    local key = id and id:match("^" .. TOGGLE_PREFIX .. "(%w+)$")
    if not key then return state end
    return state, { effect = "set_preference", key = key, value = not data.preferences[key] }
end

local function toggle_row(t, data, key)
    return {
        kind = "row", id = TOGGLE_PREFIX .. key, title = t("ui.settings." .. key),
        detail = t("ui.settings." .. key .. "_about"),
        trail = t(data.preferences[key] and "ui.settings.on" or "ui.settings.off"),
    }
end

local function language_row(t, data)
    local about = data.table_open and "ui.settings.language_locked" or "ui.settings.language_about"
    return {
        kind = "row", id = LANGUAGE_ID, title = t("ui.settings.language"), detail = t(about),
        trail = t("ui.settings.language_" .. current_language(data)),
    }
end

function settings.page(_, data, t)
    local blocks = { { kind = "heading", text = t("ui.settings.title") } }
    for _, key in ipairs(TOGGLES) do blocks[#blocks + 1] = toggle_row(t, data, key) end
    blocks[#blocks + 1] = language_row(t, data)
    return { id = "settings", back = true, blocks = blocks }
end

return settings
