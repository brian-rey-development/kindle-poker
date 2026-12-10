local badges = require("poker/ui/draw/badges")
local cards = require("poker/ui/draw/cards")
local glyphs = require("poker/ui/draw/glyphs")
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
local ROW_MIN = 72
local ROW_PAD = 12
local ROW_TRAIL_GAP = 16
local CHEVRON_SIZE = 24
local CHEVRON_STROKE = 4
local CHEVRON_GAP = 14
local SUB_LINES = 2
local TITLE_LINES = 2
local BADGE_GAP = 8
local ROW_CARD_GAP = 4
local ROW_CARDS_TRAIL = 12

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
    canvas:round_fill(rect, math.floor(rect.h / 2), ink.BLACK)
    local inner = { x = rect.x + border, y = rect.y + border, w = rect.w - 2 * border, h = rect.h - 2 * border }
    canvas:round_fill(inner, math.floor(inner.h / 2), ink.WHITE)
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
    local box = { x = cell.x + edge, y = cell.y + edge, w = cell.w - 2 * edge, h = cell.h - 2 * edge }
    if item.selected then
        canvas:round_fill(box, math.max(radius - edge, 0), ink.BLACK)
    end
    util.put(canvas, item.label, { x = cell.x + pad, w = cell.w - 2 * pad, align = "center", size = size,
        bold = true, ink = item.selected and "white" or "black", baseline = util.baseline(cell.y, cell.h, size) })
end

function tabs.paint(canvas, l, block, rect)
    local cells, box = tab_cells(l, block, rect)
    local edge, size = l.px(TAB_BORDER), tab_size(canvas, l, block, cells)
    canvas:round_fill(box, l.px(TAB_RADIUS), ink.BLACK)
    canvas:round_fill({ x = box.x + edge, y = box.y + edge, w = box.w - 2 * edge, h = box.h - 2 * edge },
        math.max(l.px(TAB_RADIUS) - edge, 0), ink.WHITE)
    for index, item in ipairs(block.items) do
        if index > 1 and not item.selected and not block.items[index - 1].selected then
            canvas:fill({ x = cells[index].x, y = box.y + edge, w = l.px(2), h = box.h - 2 * edge }, ink.BLACK)
        end
        paint_tab(canvas, l, item, cells[index], edge, size)
    end
end

local chevron_row = {}

local function value_width(canvas, l, block)
    return block.value and canvas:measure(block.value, l.text.m, true) + l.px(ROW_TRAIL_GAP) or 0
end

local function chevron_room(l)
    return math.floor(l.px(CHEVRON_SIZE) / 2) + l.px(CHEVRON_STROKE) + l.px(CHEVRON_GAP)
end

local function badge_room(canvas, l, block)
    if not block.badge then return 0 end
    return badges.size(canvas, l, block.badge) + l.px(BADGE_GAP)
end

local function cards_room(l, block)
    local count = block.cards and #block.cards or 0
    if count == 0 then return 0 end
    return count * (l.cards.mini.w + l.px(ROW_CARD_GAP)) - l.px(ROW_CARD_GAP) + l.px(ROW_CARDS_TRAIL)
end

local function paint_row_cards(canvas, l, block, rect)
    local m = l.cards.mini
    local y = rect.y + math.floor((rect.h - m.h) / 2)
    local boxes = {}
    for index = 1, #block.cards do
        boxes[index] = { x = rect.x + (index - 1) * (m.w + l.px(ROW_CARD_GAP)), y = y, w = m.w, h = m.h }
    end
    cards.row(canvas, block.cards, boxes, m)
end

function chevron_row.measure(canvas, l, block, width)
    local lead = cards_room(l, block)
    local title_room = width - lead - value_width(canvas, l, block) - chevron_room(l) - badge_room(canvas, l, block)
    local title = util.wrap(canvas, block.title, l.text.m, not block.dim, title_room, TITLE_LINES)
    local sub = block.subtitle and util.wrap(canvas, block.subtitle, l.text.s, false, width - lead - chevron_room(l),
        SUB_LINES) or {}
    local title_h, sub_h = util.line_height(l.text.m), util.line_height(l.text.s)
    local content = #title * title_h + #sub * sub_h
    local tall = lead > 0 and l.cards.mini.h + 2 * l.px(ROW_PAD) or 0
    local h = math.max(util.min_height(l, ROW_MIN), content + 2 * l.px(ROW_PAD), tall)
    return h, { title = title, sub = sub, title_h = title_h, sub_h = sub_h, content = content,
        title_room = title_room }
end

local function paint_row_head(canvas, l, block, rect, prep, top)
    local shade = block.dim and "mid" or "black"
    local x = rect.x + badge_room(canvas, l, block)
    if block.badge then
        local _, badge_h = badges.size(canvas, l, block.badge)
        badges.position(canvas, l, rect.x, top + math.floor((prep.title_h - badge_h) / 2), block.badge)
    end
    util.paint_lines(canvas, prep.title, { x = x, y = top, w = prep.title_room },
        { line_h = prep.title_h, size = l.text.m, bold = not block.dim, ink = shade })
    if not block.value then return end
    local right = rect.x + rect.w - chevron_room(l)
    util.put(canvas, block.value, { x = right - canvas:measure(block.value, l.text.m, true), w = rect.w,
        size = l.text.m, bold = true, ink = shade, baseline = util.baseline(top, prep.title_h, l.text.m) })
end

function chevron_row.paint(canvas, l, block, rect, prep)
    local top = rect.y + math.floor((rect.h - prep.content) / 2)
    local lead = cards_room(l, block)
    if lead > 0 then paint_row_cards(canvas, l, block, rect) end
    local body = { x = rect.x + lead, y = rect.y, w = rect.w - lead, h = rect.h }
    paint_row_head(canvas, l, block, body, prep, top)
    util.paint_lines(canvas, prep.sub, { x = body.x, y = top + #prep.title * prep.title_h, w = body.w },
        { line_h = prep.sub_h, size = l.text.s, ink = block.dim and "mid" or "dark" })
    local size, stroke = l.px(CHEVRON_SIZE), l.px(CHEVRON_STROKE)
    glyphs.chevron(canvas, rect.x + rect.w - math.floor(size / 2) - stroke, rect.y + math.floor((rect.h - size) / 2),
        size, block.dim and ink.MID or ink.BLACK, stroke)
    util.hairline(canvas, l, rect.x, rect.y + rect.h - 1, rect.w)
end

function chevron_row.controls(_, block, rect)
    if block.disabled or not (block.go or block.id) then return nil end
    return { { id = block.id, go = block.go, rect = rect } }
end

widgets.bar = bar
widgets.tabs = tabs
widgets.chevron_row = chevron_row

return widgets
