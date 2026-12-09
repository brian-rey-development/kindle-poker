local UIManager = require("ui/uimanager")

local demo_gateway = require("poker/ui/demo_gateway")
local i18n = require("poker/i18n/init")
local navigator = require("poker/ui/navigator")
local PageScreen = require("poker/ui/screens/page_screen")
local registry = require("poker/ui/models/registry")

local hub = {}

local function default_translator()
    return i18n.new(i18n.language_from(G_reader_settings:readSetting("language")))
end

function hub.open(options)
    local t = options.t or default_translator()
    local nav, err = navigator.new({
        screens = registry.screens(), gateway = options.gateway, t = t, start = options.start, args = options.args,
    })
    if not nav then return nil, err end
    local screen = PageScreen:new{ nav = nav, on_exit = options.on_exit }
    UIManager:show(screen)
    return screen
end

function hub.demo()
    return hub.open({ gateway = demo_gateway.new() })
end

return hub
