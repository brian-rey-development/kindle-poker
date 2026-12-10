local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local layout = require("poker/ui/layout")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local tabs = {}

local EVEN_WEIGHT = 1
local SEGMENTED_HEIGHT = 56
local SEGMENTED_BORDER = 3
local SEGMENTED_RADIUS = 10
local SEGMENTED_PAD = 6
local SEGMENTED_TAIL = 12
local SEGMENT_DIVIDER = 2
local ICON_BAR_HEIGHT = 90
local ICON_SIZE = 40
local ICON_STROKE = 3
local ICON_GAP = 6
local ICON_BAR_LINE = 2
local SELECTED_LINE = 5
local UNDERLINE_INSET = 18

local function even_cells(box, count)
    local weights = {}
    for index = 1, count do weights[index] = EVEN_WEIGHT end
    return layout.row(box, weights, 0)
end

local function floored_cells(box, count)
    local width = math.floor(box.w / count)
    local out = {}
    for index = 1, count do out[index] = { x = box.x + (index - 1) * width, y = box.y, w = width, h = box.h } end
    return out
end

local function fitted_size(canvas, l, block, cells)
    for index, item in ipairs(block.items) do
        if canvas:measure(item.label, l.text.m, true) > cells[index].w - 2 * l.px(SEGMENTED_PAD) then
            return l.text.s
        end
    end
    return l.text.m
end

local function paint_segment(canvas, l, item, cell, size)
    local pad, edge = l.px(SEGMENTED_PAD), l.px(SEGMENTED_BORDER)
    if item.selected then
        canvas:round_fill(util.inset(cell, edge), math.max(l.px(SEGMENTED_RADIUS) - edge, 0), ink.BLACK)
    end
    util.put(canvas, item.label, { x = cell.x + pad, w = cell.w - 2 * pad, align = "center", size = size,
        bold = true, ink = item.selected and "white" or "black", baseline = util.baseline(cell.y, cell.h, size) })
end

local function paint_segmented(canvas, l, block, cells, box)
    local edge, size = l.px(SEGMENTED_BORDER), fitted_size(canvas, l, block, cells)
    util.bordered(canvas, box, l.px(SEGMENTED_RADIUS), edge, ink.BLACK, ink.WHITE)
    for index, item in ipairs(block.items) do
        if index > 1 and not item.selected and not block.items[index - 1].selected then
            canvas:fill({ x = cells[index].x, y = box.y + edge, w = l.px(SEGMENT_DIVIDER), h = box.h - 2 * edge },
                ink.BLACK)
        end
        paint_segment(canvas, l, item, cells[index], size)
    end
end

local function paint_icon_tab(canvas, l, item, cell)
    local size, stroke = l.px(ICON_SIZE), math.max(l.px(ICON_STROKE), metrics.MIN_STROKE)
    local top = cell.y + l.px(ICON_BAR_LINE) + l.px(ICON_GAP)
    icons[item.icon](canvas, cell.x + math.floor((cell.w - size) / 2), top, size, stroke, ink.BLACK)
    local label_top = top + size + l.px(ICON_GAP)
    util.put(canvas, item.label, { x = cell.x, w = cell.w, align = "center", size = l.text.s,
        bold = item.selected, baseline = util.baseline(label_top, util.line_height(l.text.s), l.text.s) })
    if not item.selected then return end
    local inset = l.px(UNDERLINE_INSET)
    canvas:fill({ x = cell.x + inset, y = cell.y + cell.h - l.px(SELECTED_LINE), w = cell.w - 2 * inset,
        h = l.px(SELECTED_LINE) }, ink.BLACK)
end

local function paint_icon_bar(canvas, l, block, cells, box)
    canvas:fill({ x = box.x, y = box.y, w = box.w, h = math.max(l.px(ICON_BAR_LINE), metrics.MIN_PX) }, ink.BLACK)
    for index, cell in ipairs(cells) do paint_icon_tab(canvas, l, block.items[index], cell) end
end

local VARIANTS = {
    tabs = { height = SEGMENTED_HEIGHT, tail = SEGMENTED_TAIL, cells = even_cells, paint = paint_segmented,
        tappable = function() return true end },
    tab_bar = { height = ICON_BAR_HEIGHT, tail = 0, cells = floored_cells, paint = paint_icon_bar,
        tappable = function(item) return not item.selected end },
}

local function cells_of(l, block, rect, variant)
    local box = { x = rect.x, y = rect.y, w = rect.w, h = util.min_height(l, variant.height) }
    return variant.cells(box, #block.items), box
end

local function controls(l, block, rect, variant)
    local cells, out = cells_of(l, block, rect, variant), {}
    for index, item in ipairs(block.items) do
        if variant.tappable(item) then
            out[#out + 1] = { id = item.id, go = item.go, rect = cells[index], disabled = item.disabled }
        end
    end
    return out
end

local function handler(variant)
    return {
        measure = function(_, l) return util.min_height(l, variant.height) + l.px(variant.tail) end,
        controls = function(l, block, rect) return controls(l, block, rect, variant) end,
        paint = function(canvas, l, block, rect)
            local cells, box = cells_of(l, block, rect, variant)
            variant.paint(canvas, l, block, cells, box)
        end,
    }
end

tabs.tabs = handler(VARIANTS.tabs)
tabs.tab_bar = handler(VARIANTS.tab_bar)

return tabs
