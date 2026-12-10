local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")

local i18n = require("poker/i18n/init")
local language = require("poker/platform/language")

local Poker = WidgetContainer:extend{
    name = "poker",
    is_doc_only = false,
}

local translators = {}

local function translator()
    local ok, resolved = pcall(language.effective)
    local code = ok and resolved or i18n.FALLBACK_LANGUAGE
    translators[code] = translators[code] or i18n.new(code)
    return translators[code]
end

local function launch()
    require("poker/ui/app").open()
end

function Poker:init()
    self.ui.menu:registerToMainMenu(self)
end

function Poker.addToMainMenu(_, menu_items)
    menu_items.poker = {
        text_func = function() return translator()("ui.app.title") end,
        sorting_hint = "tools",
        callback = function()
            local ok, err = xpcall(launch, debug.traceback)
            if ok then return end
            logger.warn("Poker: could not open", err)
            UIManager:show(InfoMessage:new{ text = translator()("ui.app.open_failed") })
        end,
    }
end

return Poker
