local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")

local guard = require("poker/ui/guard")
local ko_canvas = require("poker/ui/draw/ko_canvas")
local portrait = require("poker/ui/portrait")
local refresh = require("poker/ui/refresh")
local util = require("poker/core/util")

local Screen = Device.screen

local base = {}

local methods = {}

function methods:init()
    portrait.open(self, self.setup)
end

function methods:window_setup(gestures, refresh_options)
    self.width, self.height, self.dpi = Screen:getWidth(), Screen:getHeight(), Screen:getDPI()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    self.ges_events = {}
    for event, name in pairs(gestures) do
        self.ges_events[event] = { GestureRange:new{ ges = name, range = self.dimen } }
    end
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
    end
    self.refresh = refresh.new(refresh_options)
    self.asleep = false
end

function methods:set_dirty(mode, geometry)
    UIManager:setDirty(self, function() return refresh.settle(mode), geometry end)
end

-- A failing step shows its message and goes back to what the store says, so a half-applied change never stays
-- on the screen.
function methods:safely(step)
    if guard.attempt(step, self.on_error) then return end
    pcall(self.recover, self)
end

function methods:onShow()
    self:request_refresh("full")
    return true
end

function methods:wake()
    self.asleep = false
    self.refresh:reset()
    self:request_refresh("full")
    if self.on_resume then self.on_resume() end
end

function methods:onSuspend()
    self.asleep = true
    if self.on_suspend then self.on_suspend() end
end

function methods:onResume()
    if not Device.screen_saver_mode then self:wake() end
end

function methods:onOutOfScreenSaver()
    if self.asleep then self:wake() end
end

function methods:onClose(arg)
    if not (arg and arg.keep_screensaver) then
        UIManager:close(self)
    end
end

function methods:onCloseWidget()
    ko_canvas.clear_cache()
    if self.on_closed then self.on_closed() end
    portrait.release(self)
end

methods.onSetRotationMode = portrait.ignore_rotation

function base.extend(fields)
    return InputContainer:extend(util.merge(methods, fields))
end

return base
