local cards = require("poker/ui/draw/cards")
local glyphs = require("poker/ui/draw/glyphs")
local ink = require("poker/ui/draw/ink")
local layout = require("poker/ui/layout")
local util = require("poker/ui/draw/blocks/util")

local list = {}

local ROW_MIN = 72
local ROW_PAD = 12
local COMPACT_ROW = 60
local DETAIL_LINES = 2
local TITLE_LINES = 2
local TRAIL_GAP = 16
local LOCK_SIZE = 24
local LOCK_GAP = 12
local THUMB_SIZE = 56
local THUMB_GAP = 14
local HAND_ROW = 84
local CARD_GAP = 14
local MINI_GAP = 4
local DOCK_ROW = 64
local DOCK_COLUMNS = 3
local DOCK_LINES = 2
local DOCK_PAD = 8
local RULE_HEIGHT = 16

local function control_of(_, block, rect)
    if block.disabled or not (block.go or block.id) then return nil end
    return { { id = block.id, go = block.go, rect = rect } }
end

local row = {}

local function row_indent(l, block)
    return block.locked and l.px(LOCK_SIZE + LOCK_GAP) or 0
end

local function thumb_room(l, block)
    return block.portrait and l.px(THUMB_SIZE + THUMB_GAP) or 0
end

local function title_room(l, block, trail_w, width)
    return width - row_indent(l, block) - (trail_w > 0 and trail_w + l.px(TRAIL_GAP) or 0)
end

function row.measure(canvas, l, block, full_width)
    local width = full_width - thumb_room(l, block)
    local line_h = util.line_height(l.text.s)
    local trail_w = block.trail and canvas:measure(block.trail, l.text.m, true) or 0
    local lines = block.detail and util.wrap(canvas, block.detail, l.text.s, false, width, DETAIL_LINES) or {}
    local title_lines = util.wrap(canvas, block.title, l.text.m, not block.dim, title_room(l, block, trail_w, width),
        TITLE_LINES)
    local title_h = util.line_height(l.text.m)
    local content = #title_lines * title_h + #lines * line_h
    local floor_h = util.min_height(l, block.compact and COMPACT_ROW or ROW_MIN)
    local h = math.max(floor_h, content + 2 * l.px(ROW_PAD))
    return h, { lines = lines, line_h = line_h, title_h = title_h, title_lines = title_lines, trail_w = trail_w,
        content = content }
end

local function paint_title(canvas, l, block, rect, prep, top)
    local shade = block.dim and "mid" or "black"
    local baseline = util.baseline(top, prep.title_h, l.text.m)
    if block.locked then
        glyphs.lock(canvas, rect.x, baseline - l.px(LOCK_SIZE) + math.floor(l.px(LOCK_SIZE) / 6), l.px(LOCK_SIZE),
            ink.MID)
    end
    local indent = row_indent(l, block)
    util.paint_lines(canvas, prep.title_lines, { x = rect.x + indent, y = top, w = rect.w - indent },
        { line_h = prep.title_h, size = l.text.m, bold = not block.dim, ink = shade })
    if block.trail then
        util.put(canvas, block.trail, { x = rect.x + rect.w - prep.trail_w, w = prep.trail_w, align = "right",
            size = l.text.m, bold = true, ink = shade, baseline = baseline })
    end
end

local function paint_thumb(canvas, l, block, full)
    local id = util.portrait_of(canvas, block)
    if not id then return end
    local size = l.px(THUMB_SIZE)
    util.portrait(canvas, l, id, { x = full.x, y = full.y + math.floor((full.h - size) / 2), w = size,
        h = size })
end

function row.paint(canvas, l, block, full, prep)
    local room = thumb_room(l, block)
    local rect = { x = full.x + room, y = full.y, w = full.w - room, h = full.h }
    paint_thumb(canvas, l, block, full)
    local top = rect.y + math.floor((rect.h - prep.content) / 2)
    paint_title(canvas, l, block, rect, prep, top)
    local below = top + #prep.title_lines * prep.title_h
    util.paint_lines(canvas, prep.lines, { x = rect.x, y = below, w = rect.w },
        { line_h = prep.line_h, size = l.text.s, ink = block.dim and "mid" or "dark" })
    util.hairline(canvas, l, full.x, full.y + full.h - 1, full.w)
end

row.controls = control_of

local hand_row = {}

function hand_row.measure(_, l)
    return util.min_height(l, HAND_ROW)
end

local function card_boxes(l, count, x, y)
    local m = l.cards.mini
    local out = {}
    for index = 1, count do
        out[index] = { x = x + (index - 1) * (m.w + l.px(MINI_GAP)), y = y, w = m.w, h = m.h }
    end
    return out
end

local function paint_hand(canvas, l, block, rect)
    local m = l.cards.mini
    local y = rect.y + math.floor((rect.h - m.h) / 2)
    local hero_w = #block.hero * (m.w + l.px(MINI_GAP)) - l.px(MINI_GAP)
    local slots = block.slots or #block.board
    cards.row(canvas, block.hero, card_boxes(l, #block.hero, rect.x, y), m)
    cards.row(canvas, block.board, card_boxes(l, slots, rect.x + hero_w + l.px(CARD_GAP), y), m)
end

function hand_row.paint(canvas, l, block, rect)
    paint_hand(canvas, l, block, rect)
    local half = math.floor(rect.h / 2)
    util.put(canvas, block.net_text, { x = rect.x + math.floor(rect.w / 2), w = math.floor(rect.w / 2), align = "right",
        size = l.text.m, bold = true, baseline = util.baseline(rect.y + l.px(6), half, l.text.m) })
    util.put(canvas, block.detail, { x = rect.x + math.floor(rect.w / 2), w = math.floor(rect.w / 2),
        align = "right", size = l.text.s, ink = "dark", baseline = util.baseline(rect.y + half - l.px(2), half,
            l.text.s) })
    util.hairline(canvas, l, rect.x, rect.y + rect.h - 1, rect.w)
end

hand_row.controls = control_of

local hand_cards = {}

function hand_cards.measure(_, l)
    return l.cards.mini.h + l.px(CARD_GAP)
end

function hand_cards.paint(canvas, l, block, rect)
    paint_hand(canvas, l, block, rect)
end

local dock = {}

local function dock_rows(block)
    return math.ceil(#block.items / (block.columns or DOCK_COLUMNS))
end

function dock.measure(_, l, block)
    return dock_rows(block) * util.min_height(l, DOCK_ROW)
end

local function dock_cells(l, block, rect)
    local columns = block.columns or DOCK_COLUMNS
    local cell_h = util.min_height(l, DOCK_ROW)
    local widths = layout.row({ x = rect.x, y = 0, w = rect.w, h = cell_h }, block.weights or { 1, 1, 1 }, 0)
    local out = {}
    for index, item in ipairs(block.items) do
        local col, line = (index - 1) % columns, math.floor((index - 1) / columns)
        out[index] = { item = item, rect = { x = widths[col + 1].x, y = rect.y + line * cell_h, w = widths[col + 1].w,
            h = cell_h } }
    end
    return out
end

function dock.paint(canvas, l, block, rect)
    util.hairline(canvas, l, rect.x, rect.y, rect.w)
    local size, pad = l.text.m, l.px(DOCK_PAD)
    local line_h = util.line_height(size)
    for _, cell in ipairs(dock_cells(l, block, rect)) do
        local box = { x = cell.rect.x + pad, w = cell.rect.w - 2 * pad }
        local lines = util.wrap(canvas, cell.item.label, size, false, box.w, DOCK_LINES)
        box.y = cell.rect.y + math.floor((cell.rect.h - #lines * line_h) / 2)
        util.paint_lines(canvas, lines, box, { line_h = line_h, size = size, align = "center" })
    end
end

function dock.controls(l, block, rect)
    local out = {}
    for _, cell in ipairs(dock_cells(l, block, rect)) do
        out[#out + 1] = { id = cell.item.id, go = cell.item.go, rect = cell.rect }
    end
    return out
end

local gap = {}

function gap.measure(_, l, block)
    return l.px(block.h)
end

function gap.paint() end

local rule = {}

function rule.measure(_, l)
    return l.px(RULE_HEIGHT)
end

function rule.paint(canvas, l, _, rect)
    util.hairline(canvas, l, rect.x, rect.y + math.floor(rect.h / 2), rect.w)
end

list.row = row
list.hand_row = hand_row
list.hand_cards = hand_cards
list.dock = dock
list.gap = gap
list.rule = rule

return list
