local settings = {}

local TOGGLES = { "coach", "pause" }
local TOGGLE_PREFIX = "toggle:"

function settings.initial()
    return {}
end

function settings.press(state, data, id)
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

function settings.page(_, data, t)
    local blocks = { { kind = "heading", text = t("ui.settings.title") } }
    for _, key in ipairs(TOGGLES) do blocks[#blocks + 1] = toggle_row(t, data, key) end
    blocks[#blocks + 1] = {
        kind = "row", title = t("ui.settings.language"), detail = t("ui.settings.language_about"),
        trail = t("ui.settings.language_" .. data.language),
    }
    return { id = "settings", back = true, blocks = blocks }
end

return settings
