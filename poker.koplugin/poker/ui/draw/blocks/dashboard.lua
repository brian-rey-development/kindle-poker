local buttons = require("poker/ui/draw/buttons")
local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local util = require("poker/ui/draw/blocks/util")

local dashboard = {}

local PAIR_PAD = 8
local LABEL_GAP = 6
local VALUE_PAD = 6
local LINE_GAP = 8
local COLUMN_SPLIT = 0.55
local COLUMN_PAD = 26
local DIVIDER = 2
local SEGMENTS = 20
local SEGMENT_GAP = 4
local SEGMENT_HEIGHT = 12
local SEGMENT_PAD = 8
local CARD_BORDER = 2
local CARD_RADIUS = 4
local CARD_PAD = 12
local CARD_GAP = 8
local BUTTON_HEIGHT = 72
local TAB_HEIGHT = 90
local TAB_ICON = 40
local TAB_STROKE = 3
local TAB_ICON_GAP = 6
local TAB_LINE = 2
local TAB_SELECTED_LINE = 5
local TAB_UNDERLINE_INSET = 18

local function size_of(l, block)
    return l.text[block.size or "m"]
end

local pair = {}

function pair.measure(_, l, block)
    return util.line_height(size_of(l, block)) + l.px(PAIR_PAD)
end

function pair.paint(canvas, l, block, rect)
    local size = size_of(l, block)
    local baseline = util.baseline(rect.y, util.line_height(size), size)
    util.put(canvas, block.left, { x = rect.x, w = rect.w, size = size, bold = block.bold, baseline = baseline })
    util.put(canvas, block.right, { x = rect.x, w = rect.w, align = "right", size = size, baseline = baseline })
end

local amount = {}

local function amount_size(canvas, l, block, width)
    local natural = canvas:measure(block.value, l.text.xl, true)
    if natural <= width then return l.text.xl end
    return math.max(l.text.l, math.floor(l.text.xl * width / natural))
end

function amount.measure(canvas, l, block, width)
    local head = util.line_height(l.text.s) + l.px(LABEL_GAP)
    return head + l.text.xl + l.px(VALUE_PAD), { size = amount_size(canvas, l, block, width) }
end

function amount.paint(canvas, l, block, rect, prep)
    local label_h = util.line_height(l.text.s)
    util.put(canvas, block.label, { x = rect.x, w = rect.w, size = l.text.s, bold = true,
        baseline = util.baseline(rect.y, label_h, l.text.s) })
    local top = rect.y + label_h + l.px(LABEL_GAP)
    util.put(canvas, block.value, { x = rect.x, w = rect.w, size = prep.size, bold = true,
        baseline = util.baseline(top, l.text.xl, prep.size) })
end

local line = {}

function line.measure(_, l, block)
    return math.max(l.px(block.thick or 2), 1) + l.px(LINE_GAP)
end

function line.paint(canvas, l, block, rect)
    canvas:fill({ x = rect.x, y = rect.y + math.floor(l.px(LINE_GAP) / 2), w = rect.w,
        h = math.max(l.px(block.thick or 2), 1) }, ink.BLACK)
end

local columns = {}

function columns.measure(_, l)
    return util.line_height(l.text.s) + l.px(LABEL_GAP) + util.line_height(l.text.l) + l.px(VALUE_PAD)
end

local function paint_column(canvas, l, spec, x, width, top)
    local label_h = util.line_height(l.text.s)
    util.put(canvas, spec.label, { x = x, w = width, size = l.text.s, ink = "dark",
        baseline = util.baseline(top, label_h, l.text.s) })
    local value_top = top + label_h + l.px(LABEL_GAP)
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

local segments = {}

function segments.measure(_, l, block)
    local note = block.note and util.line_height(l.text.s) + l.px(SEGMENT_PAD) or 0
    return util.line_height(l.text.m) + l.px(LABEL_GAP) + l.px(SEGMENT_HEIGHT) + l.px(SEGMENT_PAD) + note
end

local function paint_segments(canvas, l, block, rect, top)
    local gap = l.px(SEGMENT_GAP)
    local cell = math.floor((rect.w - gap * (SEGMENTS - 1)) / SEGMENTS)
    local filled = math.floor(block.ratio * SEGMENTS + 0.5)
    for index = 0, SEGMENTS - 1 do
        local shade = index < filled and ink.BLACK or ink.LIGHT
        canvas:fill({ x = rect.x + index * (cell + gap), y = top, w = cell, h = l.px(SEGMENT_HEIGHT) }, shade)
    end
end

function segments.paint(canvas, l, block, rect)
    local line_h = util.line_height(l.text.m)
    local baseline = util.baseline(rect.y, line_h, l.text.m)
    util.put(canvas, block.label, { x = rect.x, w = rect.w, size = l.text.m, baseline = baseline })
    util.put(canvas, block.value_text, { x = rect.x, w = rect.w, align = "right", size = l.text.m, bold = true,
        baseline = baseline })
    local top = rect.y + line_h + l.px(LABEL_GAP)
    paint_segments(canvas, l, block, rect, top)
    if not block.note then return end
    local note_top = top + l.px(SEGMENT_HEIGHT) + l.px(SEGMENT_PAD)
    util.put(canvas, block.note, { x = rect.x, w = rect.w, size = l.text.s, ink = "dark",
        baseline = util.baseline(note_top, util.line_height(l.text.s), l.text.s) })
end

local session = {}

local function button_height(l)
    return util.min_height(l, BUTTON_HEIGHT)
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
    return h + 2 * l.px(CARD_PAD) + 2 * l.px(CARD_GAP) + 2 * l.px(CARD_BORDER), { stacked = rows == 2 }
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
    local top = inner.y + title_h + l.px(CARD_GAP)
    util.put(canvas, block.left, { x = inner.x, w = inner.w, size = l.text.m,
        baseline = util.baseline(top, line_h, l.text.m) })
    if not block.right then return end
    if prep.stacked then top = top + line_h end
    util.put(canvas, block.right, { x = inner.x, w = inner.w, align = "right", size = l.text.m,
        baseline = util.baseline(top, line_h, l.text.m) })
end

function session.paint(canvas, l, block, rect, prep)
    canvas:frame(rect, math.max(l.px(CARD_BORDER), 1), l.px(CARD_RADIUS), ink.BLACK)
    paint_text_rows(canvas, l, block, prep, inner_of(l, rect))
    for _, control in ipairs(session.controls(l, block, rect)) do buttons.draw(canvas, l, control) end
end

local tab_bar = {}

function tab_bar.measure(_, l)
    return util.min_height(l, TAB_HEIGHT)
end

local function cells_of(rect, count)
    local width = math.floor(rect.w / count)
    local out = {}
    for index = 1, count do out[index] = { x = rect.x + (index - 1) * width, y = rect.y, w = width, h = rect.h } end
    return out
end

local function paint_tab(canvas, l, item, cell)
    local size, stroke = l.px(TAB_ICON), math.max(l.px(TAB_STROKE), 2)
    local top = cell.y + l.px(TAB_LINE) + l.px(TAB_ICON_GAP)
    icons[item.icon](canvas, cell.x + math.floor((cell.w - size) / 2), top, size, stroke, ink.BLACK)
    local label_top = top + size + l.px(TAB_ICON_GAP)
    util.put(canvas, item.label, { x = cell.x, w = cell.w, align = "center", size = l.text.s,
        bold = item.selected, baseline = util.baseline(label_top, util.line_height(l.text.s), l.text.s) })
    if not item.selected then return end
    local inset = l.px(TAB_UNDERLINE_INSET)
    canvas:fill({ x = cell.x + inset, y = cell.y + cell.h - l.px(TAB_SELECTED_LINE), w = cell.w - 2 * inset,
        h = l.px(TAB_SELECTED_LINE) }, ink.BLACK)
end

function tab_bar.paint(canvas, l, block, rect)
    canvas:fill({ x = rect.x, y = rect.y, w = rect.w, h = math.max(l.px(TAB_LINE), 1) }, ink.BLACK)
    for index, cell in ipairs(cells_of(rect, #block.items)) do paint_tab(canvas, l, block.items[index], cell) end
end

function tab_bar.controls(_, block, rect)
    local out = {}
    for index, cell in ipairs(cells_of(rect, #block.items)) do
        local item = block.items[index]
        if not item.selected then out[#out + 1] = { id = item.id, go = item.go, rect = cell } end
    end
    return out
end

dashboard.pair = pair
dashboard.amount = amount
dashboard.line = line
dashboard.columns = columns
dashboard.segments = segments
dashboard.session = session
dashboard.tab_bar = tab_bar

return dashboard
