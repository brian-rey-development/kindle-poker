local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local typeset = require("poker/ui/draw/typeset")
local core_util = require("poker/core/util")

local util = {}

local LINE_RATIO = 1.3
local INKS = { black = ink.BLACK, dark = ink.DARK, mid = ink.MID, light = ink.LIGHT, white = ink.WHITE }

function util.shade(name)
    return INKS[name or "black"]
end

function util.line_height(size)
    return core_util.round(size * LINE_RATIO)
end

function util.baseline(top, line_h, size)
    return top + geometry.half(line_h + typeset.cap(size))
end

function util.put(canvas, text, spec)
    return canvas:text(text, {
        x = spec.x, w = spec.w, align = spec.align or "left", baseline = spec.baseline, size = spec.size,
        bold = spec.bold == true, ink = util.shade(spec.ink),
    })
end

function util.inset(box, amount)
    return { x = box.x + amount, y = box.y + amount, w = box.w - 2 * amount, h = box.h - 2 * amount }
end

function util.bordered(canvas, box, radius, border, edge, fill)
    canvas:round_fill(box, radius, edge)
    canvas:round_fill(util.inset(box, border), math.max(radius - border, 0), fill)
end

function util.hairline(canvas, l, x, y, w)
    canvas:fill({ x = x, y = y, w = w, h = math.max(metrics.MIN_PX, l.px(metrics.HAIRLINE)) }, ink.LIGHT)
end

function util.portrait_of(canvas, block)
    if block.portrait and canvas:has_image("portrait", block.portrait) then return block.portrait end
    return nil
end

function util.framed_image(canvas, l, kind, id, box)
    if not canvas:image(kind, id, box) then return end
    canvas:frame(box, math.max(metrics.MIN_PX, l.px(metrics.HAIRLINE)), 0, ink.LIGHT)
end

function util.min_height(l, units)
    return math.max(l.px(units), l.touch_min)
end

function util.wrap(canvas, text, size, bold, width, max_lines)
    local lines = {}
    for paragraph in (text .. "\n"):gmatch("(.-)\n") do
        for _, line in ipairs(typeset.wrap(canvas, paragraph, size, bold, width, max_lines)) do
            lines[#lines + 1] = line
        end
    end
    if #lines > max_lines then lines = { unpack(lines, 1, max_lines) } end
    return lines
end

function util.paint_lines(canvas, lines, rect, spec)
    for index, line in ipairs(lines) do
        local top = rect.y + (index - 1) * spec.line_h
        util.put(canvas, line, {
            x = rect.x, w = rect.w, align = spec.align, baseline = util.baseline(top, spec.line_h, spec.size),
            size = spec.size, bold = spec.bold, ink = spec.ink,
        })
    end
end

return util
