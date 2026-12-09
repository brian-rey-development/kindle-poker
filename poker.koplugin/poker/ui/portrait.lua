local Device = require("device")

local portrait = {}

local LANDSCAPE_PARITY = 1

function portrait.open(widget, setup)
    local screen = Device.screen
    local rotation = screen:getRotationMode()
    if rotation % 2 == LANDSCAPE_PARITY then
        widget.restore_rotation = rotation
        screen:setRotationMode(screen.DEVICE_ROTATED_UPRIGHT)
    end
    local ok, err = xpcall(setup, debug.traceback, widget)
    if not ok then
        portrait.close(widget)
        error(err, 0)
    end
end

function portrait.close(widget)
    local rotation = widget.restore_rotation
    if not rotation then return end
    widget.restore_rotation = nil
    Device.screen:setRotationMode(rotation)
end

function portrait.ignore_rotation()
    return true
end

return portrait
