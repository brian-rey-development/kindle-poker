local glyphs = {}


function glyphs.chevron(canvas, x, y, size, shade, stroke)
    local half = math.floor(size / 2)
    for row = 0, size - 1 do
        local offset = row < half and row or size - 1 - row
        canvas:fill({ x = x + offset, y = y + row, w = stroke, h = 1 }, shade)
    end
end

return glyphs
