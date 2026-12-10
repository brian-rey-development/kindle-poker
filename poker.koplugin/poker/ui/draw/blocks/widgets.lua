local ink = require("poker/ui/draw/ink")
local layout = require("poker/ui/layout")
local util = require("poker/ui/draw/blocks/util")

local widgets = {}

local TRACK_HEIGHT = 16
local TRACK_BORDER = 2
local BAR_GAP = 6
local BAR_PAD = 12
local MIN_FILL = 0.02
local TAB_HEIGHT = 56
local TAB_BORDER = 3
local TAB_RADIUS = 10
local TAB_PAD = 6

local function share_of(ratio)
    return math.max(MIN_FILL, math.min(ratio or 0, 1))
end

local bar = {}

function bar.measure(_, l, block)
    local head = block.label and util.line_height(l.text.m) + l.px(BAR_GAP) or 0
    local note = block.note and util.line_height(l.text.s) + l.px(BAR_GAP) or 0
    return head + l.px(TRACK_HEIGHT) + note + l.px(BAR_PAD)
end

local function paint_track(canvas, l, rect, ratio)
    local border = l.px(TRACK_BORDER)
    util.bordered(canvas, rect, math.floor(rect.h / 2), border, ink.BLACK, ink.WHITE)
    local inner = util.inset(rect, border)
    if ratio <= 0 then return end
    local fill = { x = inner.x, y = inner.y, w = math.max(math.floor(inner.w * share_of(ratio)), inner.h),
        h = inner.h }
    canvas:round_fill(fill, math.floor(fill.h / 2), ink.BLACK)
end

function bar.paint(canvas, l, block, rect)
    local top = rect.y
    if block.label then
        local line_h = util.line_height(l.text.m)
        local baseline = util.baseline(top, line_h, l.text.m)
        util.put(canvas, block.label, { x = rect.x, w = rect.w, size = l.text.m, ink = "dark", baseline = baseline })
        util.put(canvas, block.value_text, { x = rect.x, w = rect.w, align = "right", size = l.text.m, bold = true,
            baseline = baseline })
        top = top + line_h + l.px(BAR_GAP)
    end
    paint_track(canvas, l, { x = rect.x, y = top, w = rect.w, h = l.px(TRACK_HEIGHT) }, block.ratio)
    if not block.note then return end
    local note_top = top + l.px(TRACK_HEIGHT) + l.px(BAR_GAP)
    util.put(canvas, block.note, { x = rect.x, w = rect.w, size = l.text.s, ink = "dark",
        baseline = util.baseline(note_top, util.line_height(l.text.s), l.text.s) })
end

local tabs = {}

function tabs.measure(_, l)
    return util.min_height(l, TAB_HEIGHT) + l.px(BAR_PAD)
end

local function tab_cells(l, block, rect)
    local weights = {}
    for index = 1, #block.items do weights[index] = 1 end
    local box = { x = rect.x, y = rect.y, w = rect.w, h = util.min_height(l, TAB_HEIGHT) }
    return layout.row(box, weights, 0), box
end

function tabs.controls(l, block, rect)
    local cells = tab_cells(l, block, rect)
    local out = {}
    for index, item in ipairs(block.items) do
        out[index] = { id = item.id, go = item.go, rect = cells[index], disabled = item.disabled }
    end
    return out
end

local function tab_size(canvas, l, block, cells)
    for index, item in ipairs(block.items) do
        if canvas:measure(item.label, l.text.m, true) > cells[index].w - 2 * l.px(TAB_PAD) then return l.text.s end
    end
    return l.text.m
end

local function paint_tab(canvas, l, item, cell, edge, size)
    local pad, radius = l.px(TAB_PAD), l.px(TAB_RADIUS)
    if item.selected then
        canvas:round_fill(util.inset(cell, edge), math.max(radius - edge, 0), ink.BLACK)
    end
    util.put(canvas, item.label, { x = cell.x + pad, w = cell.w - 2 * pad, align = "center", size = size,
        bold = true, ink = item.selected and "white" or "black", baseline = util.baseline(cell.y, cell.h, size) })
end

function tabs.paint(canvas, l, block, rect)
    local cells, box = tab_cells(l, block, rect)
    local edge, size = l.px(TAB_BORDER), tab_size(canvas, l, block, cells)
    util.bordered(canvas, box, l.px(TAB_RADIUS), edge, ink.BLACK, ink.WHITE)
    for index, item in ipairs(block.items) do
        if index > 1 and not item.selected and not block.items[index - 1].selected then
            canvas:fill({ x = cells[index].x, y = box.y + edge, w = l.px(2), h = box.h - 2 * edge }, ink.BLACK)
        end
        paint_tab(canvas, l, item, cells[index], edge, size)
    end
end

widgets.bar = bar
widgets.tabs = tabs

return widgets
