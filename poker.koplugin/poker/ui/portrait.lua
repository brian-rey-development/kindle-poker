local Device = require("device")
local Event = require("ui/event")
local UIManager = require("ui/uimanager")

local portrait = {}

local LANDSCAPE_PARITY = 1

local original_rotation
local holders = 0

local function enter()
    local screen = Device.screen
    local rotation = screen:getRotationMode()
    if holders == 0 and rotation % 2 == LANDSCAPE_PARITY then
        original_rotation = rotation
        screen:setRotationMode(screen.DEVICE_ROTATED_UPRIGHT)
    end
    holders = holders + 1
end

-- The reader and the file manager only relayout from this event, and they compare it with the current rotation,
-- so it works while the screen is still turned upright. Without a handler the display is turned back directly.
local function restore(rotation)
    UIManager:broadcastEvent(Event:new("SetRotationMode", rotation))
    if Device.screen:getRotationMode() ~= rotation then Device.screen:setRotationMode(rotation) end
end

-- The reader's own orientation comes back when the last of our screens closes, so moving from one screen
-- to the next never turns the display back and forth.
function portrait.close(widget)
    if not widget.portrait_held then return end
    widget.portrait_held = nil
    holders = holders - 1
    if holders > 0 or not original_rotation then return end
    local rotation = original_rotation
    original_rotation = nil
    restore(rotation)
end

-- A poker screen that takes over paints itself, so only the way back to KOReader needs the full refresh.
function portrait.release(widget)
    portrait.close(widget)
    if holders == 0 then UIManager:setDirty(nil, "full") end
end

function portrait.open(widget, setup)
    enter()
    widget.portrait_held = true
    local ok, err = xpcall(setup, debug.traceback, widget)
    if not ok then
        portrait.close(widget)
        error(err, 0)
    end
end

function portrait.ignore_rotation()
    return true
end

return portrait
