local UIManager = require("ui/uimanager")

local guard = require("poker/ui/guard")
local navigator = require("poker/ui/navigator")
local PageScreen = require("poker/ui/screens/page_screen")
local registry = require("poker/ui/models/registry")

local hub = {}

-- Opens the career screens over any gateway. on_exit receives the result of the screen that leaves the hub,
-- such as sitting at a table.
function hub.open(options)
    local t = options.t
    local nav, err = navigator.new({
        screens = registry.screens(), gateway = options.gateway, t = t, start = options.start, args = options.args,
    })
    if not nav then return nil, err end
    local screen = PageScreen:new{
        nav = nav, on_exit = options.on_exit, on_error = function(failure) guard.report(t, failure) end,
    }
    UIManager:show(screen)
    return screen
end

return hub
