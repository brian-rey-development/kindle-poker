local i18n = require("poker/i18n/init")

local language = {}

local SETTINGS_FILE = "settings"
local KOREADER_KEY = "language"

function language.koreader()
    if not G_reader_settings then return nil end
    return G_reader_settings:readSetting(KOREADER_KEY)
end

-- Read straight from the settings file, so the menu entry needs no game.
function language.saved_preference()
    local ok, doc = pcall(function() return require("poker/platform/storage").load(SETTINGS_FILE) end)
    local preferences = ok and type(doc) == "table" and doc.preferences or nil
    return type(preferences) == "table" and preferences.language or nil
end

function language.effective()
    return i18n.resolve(language.saved_preference(), language.koreader())
end

return language
