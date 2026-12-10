-- Letter widths close to the font on the device, as a share of the text size. The tests keep the wider
-- estimate of svg_canvas, so that they leave room to spare. Screenshots use these.
local font_widths = {}

local BOLD_FACTOR = 1.07
local LOWER, UPPER, DIGIT = 0.55, 0.69, 0.56
local OWN = {
    [" "] = 0.28, ["."] = 0.28, [","] = 0.28, [":"] = 0.28, ["'"] = 0.22, ["-"] = 0.34, ["("] = 0.34,
    [")"] = 0.34, ["·"] = 0.28, i = 0.25, j = 0.25, l = 0.25, f = 0.31, t = 0.34, r = 0.38, s = 0.5, c = 0.51,
    m = 0.85, w = 0.76, I = 0.3, M = 0.84, W = 0.94,
}

local function width_of(glyph)
    if OWN[glyph] then return OWN[glyph] end
    if glyph:match("^%d") then return DIGIT end
    if glyph:match("^%u") then return UPPER end
    return LOWER
end

function font_widths.measure(_, text, size, bold)
    local total = 0
    for glyph in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do total = total + width_of(glyph) end
    return math.floor(total * size * (bold and BOLD_FACTOR or 1))
end

return font_widths
