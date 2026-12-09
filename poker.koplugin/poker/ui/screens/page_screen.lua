local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")

local ko_canvas = require("poker/ui/draw/ko_canvas")
local page = require("poker/ui/draw/page")
local page_layout = require("poker/ui/page_layout")
local portrait = require("poker/ui/portrait")
local refresh = require("poker/ui/refresh")
local suits = require("poker/ui/draw/suits")
local table_controls = require("poker/ui/controls")

local Screen = Device.screen

local DIRECTION_NEXT = "west"
local DIRECTION_PREVIOUS = "east"

local PageScreen = InputContainer:extend{
    name = "poker_page",
    covers_fullscreen = true,
    stop_events_propagation = true,
    nav = nil,
    on_exit = nil,
    on_error = nil,
}

function PageScreen:init()
    portrait.open(self, self.setup)
end

function PageScreen:setup()
    self.width, self.height = Screen:getWidth(), Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    self.ges_events = {
        Tap = { GestureRange:new{ ges = "tap", range = self.dimen } },
        Swipe = { GestureRange:new{ ges = "swipe", range = self.dimen } },
    }
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
    end
    self.refresh = refresh.new()
    self.layout = page_layout.compute({ width = self.width, height = self.height, dpi = Screen:getDPI() })
    self.asleep = false
    self:rearrange()
end

function PageScreen:rearrange()
    self.arranged = self.nav:arrange(ko_canvas.new(nil), self.layout)
    self.tappable = page_layout.tappable(self.arranged)
end

function PageScreen:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    page.paint(ko_canvas.new(bb), self.layout, self.arranged)
end

function PageScreen:request_refresh(kind)
    if self.asleep then
        self.repaint_on_wake = true
        return
    end
    local mode = self.refresh:plan(kind, { { x = 0, y = 0, w = self.width, h = self.height } })
    UIManager:setDirty(self, function() return refresh.settle(mode), self.dimen end)
end

-- A failing step shows its message and goes back to what the store says, so a half-applied change never stays
-- on the screen.
function PageScreen:safely(step)
    local ok, err = xpcall(step, debug.traceback)
    if ok then return end
    if self.on_error then self.on_error(err) end
    pcall(function()
        self.nav:reload()
        self:rearrange()
        self:request_refresh("full")
    end)
end

function PageScreen:finish(result)
    if self.on_exit then
        local ok, err = xpcall(self.on_exit, debug.traceback, result)
        if not ok and self.on_error then self.on_error(err) end
    end
    UIManager:close(self)
end

function PageScreen:apply(kind, payload)
    if kind == "exit" then
        self:finish(payload)
        return
    end
    self:rearrange()
    self:request_refresh(kind == "screen" and "full" or "batch")
end

function PageScreen:onTap(_, ges)
    local control = table_controls.at(self.tappable, ges.pos.x, ges.pos.y)
    if control then self:safely(function() self:apply(self.nav:tap(control)) end) end
    return true
end

function PageScreen:onSwipe(_, ges)
    local direction = ges.direction
    if direction == DIRECTION_NEXT then
        self:safely(function() self:apply(self.nav:tap({ id = "page_next" })) end)
    elseif direction == DIRECTION_PREVIOUS then
        self:safely(function() self:apply(self.nav:tap({ id = "page_prev" })) end)
    end
    return true
end

function PageScreen:onBack()
    self:safely(function() self:apply(self.nav:apply({ back = true })) end)
    return true
end

function PageScreen:wake()
    self.asleep = false
    self.refresh:reset()
    self:request_refresh("full")
end

function PageScreen:onShow()
    self:request_refresh("full")
    return true
end

function PageScreen:onSuspend()
    self.asleep = true
end

function PageScreen:onResume()
    if not Device.screen_saver_mode then self:wake() end
end

function PageScreen:onOutOfScreenSaver()
    if self.asleep then self:wake() end
end

function PageScreen:onClose(arg)
    if not (arg and arg.keep_screensaver) then
        UIManager:close(self)
    end
end

PageScreen.onSetRotationMode = portrait.ignore_rotation

function PageScreen:onCloseWidget()
    suits.clear()
    ko_canvas.clear_cache()
    portrait.close(self)
    UIManager:setDirty(nil, "full")
end

return PageScreen
