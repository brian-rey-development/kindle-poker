local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")

local bubble = require("poker/ui/draw/bubble")
local controls = require("poker/ui/controls")
local guard = require("poker/ui/guard")
local interaction = require("poker/ui/interaction")
local ko_canvas = require("poker/ui/draw/ko_canvas")
local layout = require("poker/ui/layout")
local portrait = require("poker/ui/portrait")
local refresh = require("poker/ui/refresh")
local suits = require("poker/ui/draw/suits")
local table_view = require("poker/ui/draw/table")

local Screen = Device.screen

local ALWAYS_TAPPABLE = { menu = true, help = true }
local NO_BATCH_LIMIT = math.huge

local TableScreen = InputContainer:extend{
    name = "poker_table",
    covers_fullscreen = true,
    stop_events_propagation = true,
    model = nil,
    on_submit = nil,
    on_next_hand = nil,
    on_menu = nil,
    on_back = nil,
    on_closed = nil,
    on_error = nil,
    on_suspend = nil,
    on_resume = nil,
}

function TableScreen:init()
    portrait.open(self, self.setup)
end

function TableScreen:setup()
    self.width, self.height = Screen:getWidth(), Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    self.ges_events = {
        Tap = { GestureRange:new{ ges = "tap", range = self.dimen } },
        Hold = { GestureRange:new{ ges = "hold", range = self.dimen } },
    }
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
    end
    self.refresh = refresh.new({ limit = NO_BATCH_LIMIT })
    self.clips = {}
    self.interaction = interaction.new()
    self.locked = false
    self.bubble = nil
    self.asleep = false
    self.signatures = refresh.zone_signatures(self.model)
    self:relayout()
end

function TableScreen:relayout()
    self.layout = layout.compute({
        width = self.width, height = self.height, dpi = Screen:getDPI(), opponents = #self.model.seats,
    })
    self.controls = controls.build(self.layout, self.model, self.interaction)
end

function TableScreen:zone_rect(zone)
    return table_view.zone_rect(self.layout, zone)
end

function TableScreen:zone_rects(zones)
    local out = {}
    for _, zone in ipairs(zones) do
        out[#out + 1] = type(zone) == "table" and zone or self:zone_rect(zone)
    end
    return out
end

function TableScreen:note_dirty(regions)
    if not regions then
        self.full_pending, self.clips = true, {}
        return
    end
    if self.full_pending then return end
    for _, region in ipairs(regions) do self.clips[#self.clips + 1] = region end
end

function TableScreen:paint_area(canvas, clip)
    table_view.paint(canvas, self.layout, self.model, self.interaction, self.controls, clip, self.bubble)
end

function TableScreen:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local clips = not self.full_pending and self.clips or {}
    self.full_pending, self.clips = false, {}
    local canvas = ko_canvas.new(bb)
    if #clips == 0 then return self:paint_area(canvas, nil) end
    for _, clip in ipairs(clips) do self:paint_area(canvas, clip) end
end

function TableScreen:request_refresh(kind, zones)
    if self.asleep then
        self.repaint_on_wake = true
        return
    end
    local mode, regions = self.refresh:plan(kind, self:zone_rects(zones or {}))
    if not mode then return end
    self:note_dirty(regions)
    if not regions then return self:set_dirty(mode, self.dimen) end
    for _, region in ipairs(regions) do self:set_dirty(mode, Geom:new(region)) end
end

function TableScreen:set_dirty(mode, geometry)
    UIManager:setDirty(self, function() return refresh.settle(mode), geometry end)
end

function TableScreen:open_bubble(request)
    self.bubble = bubble.build(ko_canvas.new(nil), self.layout, self.model, request)
    self:request_refresh("batch", { self.bubble.bounds })
end

function TableScreen:take_bubble_bounds()
    local open = self.bubble
    self.bubble = nil
    return open and open.bounds or nil
end

function TableScreen:close_bubble()
    local bounds = self:take_bubble_bounds()
    if bounds then self:request_refresh("batch", { bounds }) end
end

function TableScreen:show_model(model, kind)
    local signatures = refresh.zone_signatures(model)
    local changed = refresh.diff(self.signatures, signatures)
    local covered = self:take_bubble_bounds()
    if covered then changed[#changed + 1] = covered end
    self.signatures = signatures
    local seats_changed = #model.seats ~= #self.model.seats
    self.model = model
    self.interaction = interaction.new()
    self.locked = false
    if seats_changed then
        self:relayout()
        kind = "full"
    end
    self.controls = controls.build(self.layout, self.model, self.interaction)
    self:request_refresh(kind or "batch", changed)
end

function TableScreen:show_advice(model)
    self.model = model
    self.signatures = refresh.zone_signatures(model)
    self.controls = controls.build(self.layout, self.model, self.interaction)
    self:request_refresh("batch", { "bottom" })
end

function TableScreen:unlock()
    self.locked = false
end

function TableScreen:press(control, hold)
    if control.id == "help" then return self:open_bubble({ kind = "all" }) end
    local state, outcome = interaction.press(self.interaction, self.model, control, hold)
    self.interaction = state
    self.controls = controls.build(self.layout, self.model, self.interaction)
    if not outcome then
        self:request_refresh("batch", { "bottom" })
    elseif outcome.submit then
        self.locked = true
        self.on_submit(outcome.submit)
    elseif outcome.next_hand then
        self.locked = true
        self.on_next_hand()
    elseif outcome.menu then
        self.on_menu()
    end
end

function TableScreen:safely(step)
    if guard.attempt(step, self.on_error) then return end
    self.locked = false
    pcall(function()
        self.interaction = interaction.new()
        self.controls = controls.build(self.layout, self.model, self.interaction)
        self:request_refresh("full")
    end)
end

function TableScreen:onTap(_, ges)
    if self.bubble then
        self:close_bubble()
        return true
    end
    local control = controls.at(self.controls, ges.pos.x, ges.pos.y)
    if control and not (self.locked and not ALWAYS_TAPPABLE[control.id]) then
        self:safely(function() self:press(control, false) end)
        return true
    end
    local request = not control and bubble.hit(self.layout, self.model, ges.pos.x, ges.pos.y)
    if request then self:safely(function() self:open_bubble(request) end) end
    return true
end

function TableScreen:onHold(_, ges)
    local control = controls.at(self.controls, ges.pos.x, ges.pos.y)
    if control and not self.locked and (control.id == "step_up" or control.id == "step_down") then
        self:safely(function() self:press(control, true) end)
    end
    return true
end

function TableScreen:onShow()
    self:request_refresh("full")
    return true
end

function TableScreen:wake()
    self.asleep = false
    self.refresh:reset()
    self:request_refresh("full")
    if self.on_resume then self.on_resume() end
end

function TableScreen:onSuspend()
    self.asleep = true
    if self.on_suspend then self.on_suspend() end
end

function TableScreen:onResume()
    if not Device.screen_saver_mode then self:wake() end
end

function TableScreen:onOutOfScreenSaver()
    if self.asleep then self:wake() end
end

function TableScreen:onBack()
    if self.on_back then self.on_back() end
    return true
end

function TableScreen:onClose(arg)
    if not (arg and arg.keep_screensaver) then
        UIManager:close(self)
    end
end

TableScreen.onSetRotationMode = portrait.ignore_rotation

function TableScreen:onCloseWidget()
    suits.clear()
    ko_canvas.clear_cache()
    if self.on_closed then self.on_closed() end
    portrait.release(self)
end

return TableScreen
