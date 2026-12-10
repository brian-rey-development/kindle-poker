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

local remembered

-- The menu entry asks on every paint, so the file is read once. The game calls use whenever the setting
-- changes.
function language.use(preference)
    remembered = { preference }
end

function language.effective()
    remembered = remembered or { language.saved_preference() }
    return i18n.resolve(remembered[1], language.koreader())
end

return language
