local glyphs = require("poker/ui/draw/glyphs")
local ink = require("poker/ui/draw/ink")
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
    util.framed_image(canvas, l, "portrait", id,
        { x = full.x, y = full.y + math.floor((full.h - size) / 2), w = size, h = size })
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

list.row = row

return list
