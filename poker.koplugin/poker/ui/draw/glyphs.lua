local ink = require("poker/ui/draw/ink")

local glyphs = {}

local SHACKLE_INSET = 0.22
local SHACKLE_HEIGHT = 0.75
local BODY_TOP = 0.42
local BODY_RADIUS = 0.12
local STROKE = 0.14
local MIN_STROKE = 2

function glyphs.lock(canvas, x, y, size, shade)
    local stroke = math.max(MIN_STROKE, math.floor(size * STROKE))
    local inset = math.floor(size * SHACKLE_INSET)
    canvas:frame({ x = x + inset, y = y, w = size - 2 * inset, h = math.floor(size * SHACKLE_HEIGHT) }, stroke,
        math.floor(size * 0.25), shade or ink.DARK)
    local top = math.floor(size * BODY_TOP)
    canvas:round_fill({ x = x, y = y + top, w = size, h = size - top }, math.floor(size * BODY_RADIUS),
        shade or ink.DARK)
end

return glyphs
