local buttons = require("poker/ui/draw/buttons")
local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local dashboard = {}

local DEFAULT_THICKNESS = 2
local VALUE_LABEL_GAP = 6
local VALUE_PAD = 6
local COLUMN_SPLIT = 0.55
local COLUMN_PAD = 26
local DIVIDER = 2
local CARD_BORDER = 2
local CARD_RADIUS = 4
local CARD_PAD = 12
local CARD_TITLE_GAP = 8

local line = {}

function line.measure(_, l, block)
    return math.max(l.px(block.thick or DEFAULT_THICKNESS), metrics.MIN_PX) + l.px(metrics.LINE_GAP)
end

function line.paint(canvas, l, block, rect)
    canvas:fill({ x = rect.x, y = rect.y + geometry.half(l.px(metrics.LINE_GAP)), w = rect.w,
        h = math.max(l.px(block.thick or DEFAULT_THICKNESS), metrics.MIN_PX) }, ink.BLACK)
end

local columns = {}

function columns.measure(_, l)
    return util.line_height(l.text.s) + l.px(VALUE_LABEL_GAP) + util.line_height(l.text.l) + l.px(VALUE_PAD)
end

local function paint_column(canvas, l, spec, x, width, top)
    local label_h = util.line_height(l.text.s)
    util.put(canvas, spec.label, { x = x, w = width, size = l.text.s, ink = "dark",
        baseline = util.baseline(top, label_h, l.text.s) })
    local value_top = top + label_h + l.px(VALUE_LABEL_GAP)
    local size = canvas:measure(spec.value, l.text.l, true) <= width and l.text.l or l.text.m
    util.put(canvas, spec.value, { x = x, w = width, size = size, bold = true,
        baseline = util.baseline(value_top, util.line_height(l.text.l), size) })
end

function columns.paint(canvas, l, block, rect)
    local split = math.floor(rect.w * COLUMN_SPLIT)
    paint_column(canvas, l, block.left, rect.x, split - l.px(COLUMN_PAD), rect.y)
    canvas:fill({ x = rect.x + split, y = rect.y, w = l.px(DIVIDER), h = rect.h - l.px(VALUE_PAD) }, ink.BLACK)
    local right_x = rect.x + split + l.px(COLUMN_PAD)
    paint_column(canvas, l, block.right, right_x, rect.x + rect.w - right_x, rect.y)
end

local session = {}

local function button_height(l)
    return util.min_height(l, metrics.BUTTON_HEIGHT)
end

local function stacked(canvas, l, block, width)
    if not block.right then return false end
    local room = width - 2 * l.px(CARD_PAD + CARD_BORDER)
    return canvas:measure(block.left, l.text.m, false) + canvas:measure(block.right, l.text.m, false)
        + l.px(CARD_PAD) > room
end

function session.measure(canvas, l, block, width)
    local rows = stacked(canvas, l, block, width) and 2 or 1
    local h = util.line_height(l.text.l) + rows * util.line_height(l.text.m) + button_height(l)
    return h + 2 * l.px(CARD_PAD) + 2 * l.px(CARD_TITLE_GAP) + 2 * l.px(CARD_BORDER), { stacked = rows == 2 }
end

local function inner_of(l, rect)
    local inset = l.px(CARD_BORDER) + l.px(CARD_PAD)
    return { x = rect.x + inset, y = rect.y + inset, w = rect.w - 2 * inset, h = rect.h - 2 * inset }
end

function session.controls(l, block, rect)
    local inner = inner_of(l, rect)
    local h = button_height(l)
    return { { id = block.id, go = block.go, label = block.action, style = "filled",
        rect = { x = inner.x, y = inner.y + inner.h - h, w = inner.w, h = h } } }
end

local function paint_text_rows(canvas, l, block, prep, inner)
    local title_h, line_h = util.line_height(l.text.l), util.line_height(l.text.m)
    util.put(canvas, block.title, { x = inner.x, w = inner.w, size = l.text.l, bold = true,
        baseline = util.baseline(inner.y, title_h, l.text.l) })
    local top = inner.y + title_h + l.px(CARD_TITLE_GAP)
    util.put(canvas, block.left, { x = inner.x, w = inner.w, size = l.text.m,
        baseline = util.baseline(top, line_h, l.text.m) })
    if not block.right then return end
    if prep.stacked then top = top + line_h end
    util.put(canvas, block.right, { x = inner.x, w = inner.w, align = "right", size = l.text.m,
        baseline = util.baseline(top, line_h, l.text.m) })
end

function session.paint(canvas, l, block, rect, prep)
    canvas:frame(rect, math.max(l.px(CARD_BORDER), metrics.MIN_PX), l.px(CARD_RADIUS), ink.BLACK)
    paint_text_rows(canvas, l, block, prep, inner_of(l, rect))
    for _, control in ipairs(session.controls(l, block, rect)) do buttons.draw(canvas, l, control) end
end

dashboard.line = line
dashboard.columns = columns
dashboard.session = session

return dashboard
