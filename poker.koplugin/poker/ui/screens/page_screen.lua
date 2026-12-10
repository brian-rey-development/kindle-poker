local UIManager = require("ui/uimanager")

local base = require("poker/ui/screens/base")
local clock = require("poker/platform/clock")
local controls = require("poker/ui/controls")
local guard = require("poker/ui/guard")
local ko_canvas = require("poker/ui/draw/ko_canvas")
local page = require("poker/ui/draw/page")
local page_layout = require("poker/ui/page_layout")

local DIRECTION_NEXT = "west"
local DIRECTION_PREVIOUS = "east"
local GESTURES = { Tap = "tap", Swipe = "swipe" }
-- Long enough to swallow the second half of a double tap, short enough that nobody waits for it.
local SETTLE_MS = 500

local PageScreen = base.extend{
    name = "poker_page",
    covers_fullscreen = true,
    stop_events_propagation = true,
    nav = nil,
    on_exit = nil,
    on_error = nil,
    now_ms = clock.now_ms,
}

function PageScreen:setup()
    self:window_setup(GESTURES)
    -- What is due depends on the day, so the screen reads its data again after the Kindle sleeps.
    self.on_resume = function() self:safely(function() self:recover() end) end
    self.layout = page_layout.compute({ width = self.width, height = self.height, dpi = self.dpi })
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
    if self.asleep then return end
    local mode = self.refresh:plan(kind, { { x = 0, y = 0, w = self.width, h = self.height } })
    self:set_dirty(mode, self.dimen)
end

function PageScreen:recover()
    self.nav:reload()
    self:rearrange()
    self:request_refresh("full")
end

function PageScreen:finish(result)
    if self.on_exit then
        guard.attempt(self.on_exit, self.on_error, result)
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

-- A page with a stage swaps its buttons when the stage changes, and a second tap aimed at the old ones
-- would answer for the player. So taps wait a moment after each change.
function PageScreen:tap(control)
    local before = self.nav:page().stage
    self:apply(self.nav:tap(control))
    local stage = self.nav:page().stage
    if stage and stage ~= before then self.deaf_until = self.now_ms() + SETTLE_MS end
end

function PageScreen:onTap(_, ges)
    if self.deaf_until and self.now_ms() < self.deaf_until then return true end
    local control = controls.at(self.tappable, ges.pos.x, ges.pos.y)
    if control then self:safely(function() self:tap(control) end) end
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

return PageScreen
