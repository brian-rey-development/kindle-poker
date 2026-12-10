local geometry = require("poker/ui/draw/geometry")
local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local typeset = require("poker/ui/draw/typeset")
local util = require("poker/ui/draw/blocks/util")

local buttons = {}

local RADIUS = 10
local BORDER = 3
local TEXT_PAD = 8
local GLYPH_BAR = 4
local GLYPH_RATIO = 0.36
local DISABLED_TEXT = ink.MID

local function edge_ink(control)
    return control.disabled and ink.LIGHT or ink.BLACK
end

local function is_filled(control)
    return control.style == "filled" and not control.disabled
end

local function paint_body(canvas, l, control)
    local rect, radius, border = control.rect, l.px(RADIUS), l.px(BORDER)
    if is_filled(control) then
        canvas:round_fill(rect, radius, edge_ink(control))
        return
    end
    util.bordered(canvas, rect, radius, border, edge_ink(control), ink.WHITE)
end

local function draw_glyph(canvas, l, control, shade)
    local rect = control.rect
    local arm = math.floor(math.min(rect.w, rect.h) * GLYPH_RATIO)
    local bar = math.max(l.px(GLYPH_BAR), metrics.MIN_STROKE)
    local cx, cy = rect.x + geometry.half(rect.w), rect.y + geometry.half(rect.h)
    canvas:fill({ x = cx - arm, y = cy - geometry.half(bar), w = 2 * arm, h = bar }, shade)
    if control.glyph == "plus" then
        canvas:fill({ x = cx - geometry.half(bar), y = cy - arm, w = bar, h = 2 * arm }, shade)
    end
end

local function label_sizes(l, control)
    if control.compact then return l.text.m, l.text.s end
    return l.text.l, l.text.m
end

local function fitted(canvas, text, size, smaller, width, bold)
    if canvas:measure(text, size, bold) > width then return smaller end
    return size
end

local function draw_label(canvas, l, control, shade)
    local rect, pad = control.rect, l.px(TEXT_PAD)
    local label_size, detail_size = label_sizes(l, control)
    local spec = { x = rect.x + pad, w = rect.w - 2 * pad, align = "center", ink = shade }
    label_size = fitted(canvas, control.label, label_size, l.text.m, spec.w, true)
    if control.detail then detail_size = fitted(canvas, control.detail, detail_size, l.text.s, spec.w, false) end
    if not control.detail then
        canvas:text(control.label, { x = spec.x, w = spec.w, align = "center", ink = shade,
            baseline = typeset.baseline_in(rect, label_size), size = label_size, bold = true })
        return
    end
    local block = typeset.cap(label_size) + l.px(metrics.LINE_GAP) + typeset.cap(detail_size)
    local top = rect.y + geometry.centered(rect.h, block)
    canvas:text(control.label, { x = spec.x, w = spec.w, align = "center", ink = shade,
        baseline = top + typeset.cap(label_size), size = label_size, bold = true })
    canvas:text(control.detail, { x = spec.x, w = spec.w, align = "center", ink = shade,
        baseline = top + block, size = detail_size, bold = false })
end

-- The icon and the label are centred as one.
local function draw_marked_label(canvas, l, control, shade)
    local rect, size = control.rect, label_sizes(l, control)
    local room, width = l.px(metrics.ICON_ROOM), canvas:measure(control.label, size, true)
    local x = rect.x + geometry.centered(rect.w, room + width)
    icons.mark(canvas, l, control.icon, x, rect, shade)
    canvas:text(control.label, { x = x + room, w = width, align = "left", ink = shade,
        baseline = typeset.baseline_in(rect, size), size = size, bold = true })
end

function buttons.draw(canvas, l, control)
    local shade = DISABLED_TEXT
    if not control.disabled then shade = is_filled(control) and ink.WHITE or ink.BLACK end
    paint_body(canvas, l, control)
    if control.glyph then
        draw_glyph(canvas, l, control, shade)
    elseif control.icon then
        draw_marked_label(canvas, l, control, shade)
    else
        draw_label(canvas, l, control, shade)
    end
end

return buttons
