local cards = require("poker/ui/draw/cards")
local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")
local core_util = require("poker/core/util")

local media = {}

local CARDS_PAD = 10
local STRIP_GAP = 8
local ZERO_LINE = 2
local MIN_COLUMNS = 2
local PICTURE_PAD = 14
local DEFAULT_PICTURE_RATIO = 0.3
local CHART_HEIGHT = 220
local CHART_HEAD_GAP = 10
local CHART_FOOT = 6
local LINE_THICKNESS = 4
local COLUMN_WIDTH = 2
local MIN_SPAN = 1
local EMPTY_LINES = 2

local card_strip = {}

function card_strip.measure(_, l, block)
    return l.cards[block.size or "board"].h + l.px(CARDS_PAD)
end

local function strip_boxes(l, block, rect)
    local m = l.cards[block.size or "board"]
    local count = block.slots or #block.cards
    local gap = l.px(STRIP_GAP)
    local total = count * m.w + (count - 1) * gap
    local x = block.align == "left" and rect.x or rect.x + geometry.centered(rect.w, total)
    local out = {}
    for index = 1, count do out[index] = { x = x + (index - 1) * (m.w + gap), y = rect.y, w = m.w, h = m.h } end
    return out
end

function card_strip.paint(canvas, l, block, rect)
    cards.row(canvas, block.cards, strip_boxes(l, block, rect), l.cards[block.size or "board"])
end

local chart = {}

function chart.measure(_, l)
    return l.px(CHART_HEIGHT)
end

local function value_at(series, t)
    local position = t * (#series - 1) + 1
    local low = math.floor(position)
    local high = math.min(low + 1, #series)
    return series[low] + (series[high] - series[low]) * (position - low)
end

local function bounds_of(series)
    local low, high = 0, 0
    for _, value in ipairs(series) do
        low, high = math.min(low, value), math.max(high, value)
    end
    return low, math.max(high, low + MIN_SPAN)
end

local function plot_rect(l, rect)
    local head = util.line_height(l.text.m) + l.px(CHART_HEAD_GAP)
    return { x = rect.x, y = rect.y + head, w = rect.w, h = rect.h - head - l.px(CHART_FOOT) }
end

local function paint_head(canvas, l, block, rect)
    local line_h = util.line_height(l.text.m)
    local baseline = util.baseline(rect.y, line_h, l.text.m)
    util.put(canvas, block.caption, { x = rect.x, w = rect.w, size = l.text.s, ink = "dark", baseline = baseline })
    util.put(canvas, block.last_text, { x = rect.x, w = rect.w, align = "right", size = l.text.m, bold = true,
        baseline = baseline })
end

local function label_room(canvas, l, block)
    local widest = math.max(block.min_text and canvas:measure(block.min_text, l.text.s, true) or 0,
        block.max_text and canvas:measure(block.max_text, l.text.s, true) or 0)
    return widest > 0 and widest + l.px(metrics.LABEL_GAP) or 0
end

local function extreme_of(series, better)
    local best = 1
    for index, value in ipairs(series) do
        if better(value, series[best]) then best = index end
    end
    return series[best]
end

local function paint_label(canvas, l, text, y, plot, room)
    if not text then return end
    local line_h = util.line_height(l.text.s)
    local top = core_util.clamp(y - geometry.half(line_h), plot.y, plot.y + plot.h - line_h)
    util.put(canvas, text, { x = plot.x + plot.w - room + l.px(metrics.LABEL_GAP), w = room - l.px(metrics.LABEL_GAP),
        align = "right", size = l.text.s, bold = true, baseline = util.baseline(top, line_h, l.text.s) })
end

local function paint_curve(canvas, series, area, scale)
    local thick, col_w = scale.thick, scale.col_w
    local columns = math.max(math.floor(area.w / col_w), MIN_COLUMNS)
    local previous = scale.y_of(series[1])
    for column = 0, columns - 1 do
        local y = scale.y_of(value_at(series, column / (columns - 1)))
        local top, bottom = math.min(previous, y), math.max(previous, y)
        canvas:fill({ x = area.x + column * col_w, y = top, w = col_w, h = bottom - top + thick }, ink.BLACK)
        previous = y
    end
end

local function paint_extremes(canvas, l, block, plot, room, scale)
    local half = geometry.half(scale.thick)
    local top_y = scale.y_of(extreme_of(block.series, function(a, b) return a > b end)) + half
    local bottom_y = scale.y_of(extreme_of(block.series, function(a, b) return a < b end)) + half
    paint_label(canvas, l, block.max_text, top_y, plot, room)
    if math.abs(bottom_y - top_y) >= util.line_height(l.text.s) then
        paint_label(canvas, l, block.min_text, bottom_y, plot, room)
    end
end

local function scale_of(l, series, area)
    local low, high = bounds_of(series)
    local thick = l.px(LINE_THICKNESS)
    local usable = area.h - thick
    return { thick = thick, col_w = l.px(COLUMN_WIDTH),
        y_of = function(value) return area.y + math.floor((high - value) / (high - low) * usable) end }
end

local function paint_series(canvas, l, block, plot)
    local room = label_room(canvas, l, block)
    local area = { x = plot.x, y = plot.y, w = plot.w - room, h = plot.h }
    local scale = scale_of(l, block.series, area)
    local zero_h = math.max(metrics.MIN_STROKE, l.px(ZERO_LINE))
    canvas:fill({ x = area.x, y = scale.y_of(0) + geometry.half(scale.thick) - 1, w = area.w, h = zero_h }, ink.MID)
    paint_curve(canvas, block.series, area, scale)
    paint_extremes(canvas, l, block, plot, room, scale)
end

function chart.paint(canvas, l, block, rect)
    paint_head(canvas, l, block, rect)
    local plot = plot_rect(l, rect)
    if #block.series < 2 then
        local line_h = util.line_height(l.text.m)
        local lines = util.wrap(canvas, block.empty_text, l.text.m, false, plot.w, EMPTY_LINES)
        util.paint_lines(canvas, lines, { x = plot.x, y = plot.y + geometry.centered(plot.h, #lines * line_h),
            w = plot.w }, { line_h = line_h, size = l.text.m, ink = "mid", align = "center" })
        return
    end
    paint_series(canvas, l, block, plot)
end

local picture = {}

local function picture_height(block, width)
    return core_util.round(width * (block.ratio or DEFAULT_PICTURE_RATIO))
end

function picture.measure(canvas, l, block, width)
    if not canvas:has_image("illustration", block.illustration) then return 0, { shown = false } end
    return picture_height(block, width) + l.px(PICTURE_PAD), { shown = true }
end

function picture.paint(canvas, l, block, rect, prep)
    if not prep.shown then return end
    local box = { x = rect.x, y = rect.y, w = rect.w, h = picture_height(block, rect.w) }
    util.framed_image(canvas, l, "illustration", block.illustration, box)
end

media.cards = card_strip
media.picture = picture
media.chart = chart

return media
