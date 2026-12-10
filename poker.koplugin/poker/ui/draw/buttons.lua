local geometry = require("poker/ui/draw/geometry")
local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local typeset = require("poker/ui/draw/typeset")
local util = require("poker/ui/draw/blocks/util")
local core_util = require("poker/core/util")

local buttons = {}

local RADIUS = 10
local BORDER = 3
local TEXT_PAD = 8
local GLYPH_BAR = 4
local GLYPH_RATIO = 0.36
local DISABLED_TEXT = ink.MID
local PICTURE_GAP = 8
local PICTURE_HALO = 3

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

local function picture_of(canvas, control)
    local id = control.action_icon
    return id and canvas:has_image("action", id) and id or nil
end

-- The pictures have a white background, so a filled button frames them in white instead of leaving a hard square.
local function draw_picture(canvas, l, control, id, box)
    if is_filled(control) then
        local halo = l.px(PICTURE_HALO)
        canvas:round_fill({ x = box.x - halo, y = box.y - halo, w = box.w + 2 * halo, h = box.h + 2 * halo },
            l.px(RADIUS), ink.WHITE)
    end
    canvas:image("action", id, box)
end

-- The picture and the label are centred as one. A button too narrow for both keeps only the label.
local function draw_title(canvas, l, control, spec)
    local id = picture_of(canvas, control)
    local size, gap = l.px(metrics.ACTION_SIZE), l.px(PICTURE_GAP)
    local width = canvas:measure(control.label, spec.size, true)
    if not id or size + gap + width > spec.w then
        canvas:text(control.label, spec)
        return
    end
    local x = spec.x + geometry.centered(spec.w, size + gap + width)
    local middle = spec.baseline - geometry.half(typeset.cap(spec.size))
    draw_picture(canvas, l, control, id, { x = x, y = middle - geometry.half(size), w = size, h = size })
    canvas:text(control.label, core_util.merge(spec, { x = x + size + gap, w = width, align = "left" }))
end

-- A picture is taller than the letters, so the title line makes room for it above the detail.
local function draw_two_lines(canvas, l, control, title, detail_size)
    local rect = control.rect
    local row = picture_of(canvas, control) and l.px(metrics.ACTION_SIZE) or typeset.cap(title.size)
    local block = row + l.px(metrics.LINE_GAP) + typeset.cap(detail_size)
    local top = rect.y + geometry.centered(rect.h, block)
    title.baseline = top + geometry.half(row + typeset.cap(title.size))
    draw_title(canvas, l, control, title)
    canvas:text(control.detail, { x = title.x, w = title.w, align = "center", ink = title.ink,
        baseline = top + block, size = detail_size, bold = false })
end

-- Beside a picture the label may go down one more size before the picture is given up.
local function title_size(canvas, l, control, size, width)
    if not picture_of(canvas, control) then return fitted(canvas, control.label, size, l.text.m, width, true) end
    local room = width - l.px(metrics.ACTION_SIZE + PICTURE_GAP)
    local medium = fitted(canvas, control.label, size, l.text.m, room, true)
    return fitted(canvas, control.label, medium, l.text.s, room, true)
end

local function draw_label(canvas, l, control, shade)
    local rect, pad = control.rect, l.px(TEXT_PAD)
    local label_size, detail_size = label_sizes(l, control)
    local x, w = rect.x + pad, rect.w - 2 * pad
    local size = title_size(canvas, l, control, label_size, w)
    local title = { x = x, w = w, align = "center", ink = shade, size = size, bold = true }
    if not control.detail then
        title.baseline = typeset.baseline_in(rect, size)
        return draw_title(canvas, l, control, title)
    end
    draw_two_lines(canvas, l, control, title, fitted(canvas, control.detail, detail_size, l.text.s, w, false))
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
