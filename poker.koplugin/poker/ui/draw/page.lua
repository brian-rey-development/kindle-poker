local blocks_input = require("poker/ui/draw/blocks/input")
local geometry = require("poker/ui/draw/geometry")
local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local page = {}

local PAGER_RULE_GAP = 4

local TITLE_RULE = 2
local ARROW_GAP = 8
local ARROW_SIZE = 14
local ARROW_STROKE = 2

local function paint_action(canvas, l, chrome)
    local rect = chrome.back.rect
    local arrow, gap = l.px(ARROW_SIZE), l.px(ARROW_GAP)
    local right = rect.x + rect.w - l.px(metrics.BACK_OVERHANG)
    local label = chrome.back.label or chrome.labels.back
    local width = canvas:measure(label, l.text.m, true)
    util.put(canvas, label, { x = right - arrow - gap - width, w = width, size = l.text.m, bold = true,
        baseline = util.baseline(rect.y, rect.h, l.text.m) })
    local stroke = math.max(metrics.MIN_STROKE, l.px(ARROW_STROKE))
    icons.arrow_out(canvas, right - arrow, rect.y + geometry.centered(rect.h, arrow), arrow, stroke, ink.BLACK)
end

local function paint_title(canvas, l, chrome)
    local rect = chrome.back.rect
    util.put(canvas, chrome.title, { x = l.left, w = l.content_width - rect.w, size = l.text.m, bold = true,
        baseline = util.baseline(rect.y, rect.h, l.text.m) })
    canvas:fill({ x = l.left, y = rect.h - l.px(TITLE_RULE), w = l.content_width, h = l.px(TITLE_RULE) }, ink.BLACK)
    paint_action(canvas, l, chrome)
end

local function paint_back(canvas, l, chrome)
    if not chrome.back then return end
    if chrome.title then return paint_title(canvas, l, chrome) end
    local rect = chrome.back.rect
    util.put(canvas, chrome.back.label or chrome.labels.back, { x = l.left, w = rect.w, size = l.text.m, bold = true,
        baseline = util.baseline(rect.y, rect.h, l.text.m) })
end

local function paint_pager(canvas, l, chrome, arranged)
    if not chrome.pager then return end
    local rect = chrome.pager
    util.hairline(canvas, l, rect.x, rect.y, rect.w)
    local baseline = util.baseline(rect.y + l.px(PAGER_RULE_GAP), rect.h, l.text.m)
    local function side(control, label, align)
        local shade = control.disabled and "light" or "black"
        util.put(canvas, label, { x = control.rect.x, w = control.rect.w, align = align, size = l.text.m, bold = true,
            ink = shade, baseline = baseline })
    end
    side(chrome.prev, chrome.labels.prev, "left")
    side(chrome.next, chrome.labels.next, "right")
    util.put(canvas, chrome.labels.counter(arranged.index, arranged.pages), { x = rect.x, w = rect.w,
        align = "center", size = l.text.s, ink = "dark", baseline = baseline })
end

function page.paint(canvas, l, arranged)
    canvas:fill({ x = 0, y = 0, w = l.width, h = l.height }, ink.WHITE)
    paint_back(canvas, l, arranged.chrome)
    for _, entry in ipairs(arranged.items) do
        entry.handler.paint(canvas, l, entry.block, entry.rect, entry.prep)
    end
    paint_pager(canvas, l, arranged.chrome, arranged)
    if arranged.chrome.footer then blocks_input.paint_controls(canvas, l, arranged.chrome.footer) end
end

return page
