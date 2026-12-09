local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")

local i18n = require("poker/i18n/init")

local Poker = WidgetContainer:extend{
    name = "poker",
    is_doc_only = false,
}

local function translator()
    return i18n.new(i18n.language_from(G_reader_settings:readSetting("language")))
end

-- The demo table is what opens until the engine, the rivals and the career are wired into ui/app.lua.
local function launch()
    require("poker/ui/app").demo()
end

function Poker:init()
    self.ui.menu:registerToMainMenu(self)
end

function Poker.addToMainMenu(_, menu_items)
    local t = translator()
    menu_items.poker = {
        text = t("ui.app.title"),
        sorting_hint = "tools",
        callback = function()
            local ok, err = pcall(launch)
            if ok then return end
            logger.warn("Poker: could not open", err)
            UIManager:show(InfoMessage:new{ text = t("ui.app.open_failed") })
        end,
    }
end

return Poker
