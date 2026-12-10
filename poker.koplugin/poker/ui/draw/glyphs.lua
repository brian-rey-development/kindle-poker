local geometry = require("poker/ui/draw/geometry")
local metrics = require("poker/ui/draw/metrics")

local glyphs = {}

function glyphs.chevron(canvas, x, y, size, shade, stroke)
    local half = geometry.half(size)
    for row = 0, size - 1 do
        local offset = row < half and row or size - 1 - row
        canvas:fill({ x = x + offset, y = y + row, w = stroke, h = metrics.SCANLINE }, shade)
    end
end

return glyphs
