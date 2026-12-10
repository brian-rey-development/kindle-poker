local geometry = require("poker/ui/draw/geometry")
local icons = require("poker/ui/draw/icons")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local text = {}

local HEADING_LINES = 2
local HEADING_SUB_GAP = 4
local HEADING_PAD = 12
local PORTRAIT_SIZE = 112
local PORTRAIT_GAP = 16
local PARAGRAPH_MAX_LINES = 12
local STAT_HEAD = 44
local STAT_NOTE_LINES = 3
local STAT_PAD = 12
local VALUE_GAP = 16

local heading = {}

local function portrait_room(canvas, l, block)
    return util.portrait_of(canvas, block) and l.px(PORTRAIT_SIZE + PORTRAIT_GAP) or 0
end

function heading.measure(canvas, l, block, width)
    local room = portrait_room(canvas, l, block)
    local line_h = util.line_height(l.text.l)
    local lines = util.wrap(canvas, block.text, l.text.l, true, width - room, HEADING_LINES)
    local text_h = #lines * line_h
    if block.sub then text_h = text_h + l.px(HEADING_SUB_GAP) + util.line_height(l.text.s) end
    local h = math.max(text_h, room > 0 and l.px(PORTRAIT_SIZE) or 0) + l.px(HEADING_PAD)
    return h, { lines = lines, line_h = line_h, room = room, text_h = text_h }
end

function heading.paint(canvas, l, block, rect, prep)
    local size = l.px(PORTRAIT_SIZE)
    local id = util.portrait_of(canvas, block)
    if id then util.framed_image(canvas, l, "portrait", id, { x = rect.x, y = rect.y, w = size, h = size }) end
    local lead = id and math.max(0, geometry.centered(size, prep.text_h)) or 0
    local body = { x = rect.x + prep.room, y = rect.y + lead, w = rect.w - prep.room }
    util.paint_lines(canvas, prep.lines, body, { line_h = prep.line_h, size = l.text.l, bold = true, ink = "black" })
    if not block.sub then return end
    local top = body.y + #prep.lines * prep.line_h + l.px(HEADING_SUB_GAP)
    util.put(canvas, block.sub, { x = body.x, w = body.w, baseline = util.baseline(top, util.line_height(l.text.s),
        l.text.s), size = l.text.s, ink = "dark" })
end

local paragraph = {}

local function paint_marks(canvas, l, block, rect, line_h)
    local size = l.px(metrics.ACTION_SIZE)
    if block.action_icon then
        canvas:image("action", block.action_icon,
            { x = rect.x, y = rect.y + geometry.centered(line_h, size), w = size, h = size })
    end
    if block.icon then
        local x = rect.x + geometry.centered(size, l.px(metrics.ICON_SIZE))
        icons.mark(canvas, l, block.icon, x, { y = rect.y, h = line_h }, ink.BLACK)
    end
end

-- A block with an icon, or indented under one, leaves a column free on its left.
function paragraph.measure(canvas, l, block, width)
    local size = l.text[block.size or "m"]
    local line_h = util.line_height(size)
    local marked = block.action_icon or block.icon or block.indent
    local room = marked and l.px(metrics.ACTION_COLUMN) or 0
    local lines = util.wrap(canvas, block.text, size, block.bold, width - room,
        block.max_lines or PARAGRAPH_MAX_LINES)
    return #lines * line_h, { lines = lines, line_h = line_h, size = size, room = room }
end

function paragraph.paint(canvas, l, block, rect, prep)
    paint_marks(canvas, l, block, rect, prep.line_h)
    local body = { x = rect.x + prep.room, y = rect.y, w = rect.w - prep.room }
    util.paint_lines(canvas, prep.lines, body, {
        line_h = prep.line_h, size = prep.size, bold = block.bold, ink = block.ink or "black", align = block.align,
    })
end

local stat = {}

function stat.measure(canvas, l, block, width)
    local note_h = util.line_height(l.text.s)
    local lines = block.note and util.wrap(canvas, block.note, l.text.s, false, width, STAT_NOTE_LINES) or {}
    return l.px(STAT_HEAD) + #lines * note_h + l.px(STAT_PAD), { lines = lines, line_h = note_h }
end

function stat.paint(canvas, l, block, rect, prep)
    local head_h = l.px(STAT_HEAD)
    local value_w = canvas:measure(block.value, l.text.l, true)
    util.put(canvas, block.label, { x = rect.x, w = rect.w - value_w - l.px(VALUE_GAP), size = l.text.m, bold = true,
        baseline = util.baseline(rect.y, head_h, l.text.m) })
    util.put(canvas, block.value, { x = rect.x + rect.w - value_w, w = value_w, align = "right", size = l.text.l,
        bold = true, baseline = util.baseline(rect.y, head_h, l.text.l) })
    util.paint_lines(canvas, prep.lines, { x = rect.x, y = rect.y + head_h, w = rect.w },
        { line_h = prep.line_h, size = l.text.s, ink = "dark" })
end

text.heading = heading
text.text = paragraph
text.stat = stat

return text
