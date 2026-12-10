local util = require("poker/ui/draw/blocks/util")

local text = {}

local HEADING_LINES = 2
local HEADING_SUB_GAP = 4
local HEADING_PAD = 12
local PORTRAIT_SIZE = 112
local PORTRAIT_GAP = 16
local PARAGRAPH_MAX_LINES = 12
local HERO_GAPS = { label = 4, value = 4, bottom = 20 }
local FACT_HEIGHT = 44
local FACT_GAP = 12
local STAT_HEAD = 44
local STAT_NOTE_LINES = 2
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
    local lead = id and math.max(0, math.floor((size - prep.text_h) / 2)) or 0
    local body = { x = rect.x + prep.room, y = rect.y + lead, w = rect.w - prep.room }
    util.paint_lines(canvas, prep.lines, body, { line_h = prep.line_h, size = l.text.l, bold = true, ink = "black" })
    if not block.sub then return end
    local top = body.y + #prep.lines * prep.line_h + l.px(HEADING_SUB_GAP)
    util.put(canvas, block.sub, { x = body.x, w = body.w, baseline = util.baseline(top, util.line_height(l.text.s),
        l.text.s), size = l.text.s, ink = "dark" })
end

local paragraph = {}

function paragraph.measure(canvas, l, block, width)
    local size = l.text[block.size or "m"]
    local line_h = util.line_height(size)
    local lines = util.wrap(canvas, block.text, size, block.bold, width, block.max_lines or PARAGRAPH_MAX_LINES)
    return #lines * line_h, { lines = lines, line_h = line_h, size = size }
end

function paragraph.paint(canvas, _, block, rect, prep)
    util.paint_lines(canvas, prep.lines, rect, {
        line_h = prep.line_h, size = prep.size, bold = block.bold, ink = block.ink or "black", align = block.align,
    })
end

local hero = {}

local HERO_SUB_LINES = 2

local function hero_size(canvas, l, value, width)
    local natural = canvas:measure(value, l.text.xl, true)
    if natural <= width then return l.text.xl end
    return math.max(l.text.l, math.floor(l.text.xl * width / natural))
end

function hero.measure(canvas, l, block, width)
    local sub_h = util.line_height(l.text.m)
    local lines = block.sub and util.wrap(canvas, block.sub, l.text.m, false, width, HERO_SUB_LINES) or {}
    local gaps = HERO_GAPS
    local h = util.line_height(l.text.s) + l.px(gaps.label) + util.line_height(l.text.xl) + l.px(gaps.value)
    return h + #lines * sub_h + l.px(gaps.bottom),
        { size = hero_size(canvas, l, block.value, width), lines = lines, sub_h = sub_h }
end

function hero.paint(canvas, l, block, rect, prep)
    local label_h, value_h = util.line_height(l.text.s), util.line_height(l.text.xl)
    local y = rect.y
    util.put(canvas, block.label, { x = rect.x, w = rect.w, align = "center", size = l.text.s, ink = "dark",
        baseline = util.baseline(y, label_h, l.text.s) })
    y = y + label_h + l.px(HERO_GAPS.label)
    util.put(canvas, block.value, { x = rect.x, w = rect.w, align = "center", size = prep.size, bold = true,
        baseline = util.baseline(y, value_h, prep.size) })
    y = y + value_h + l.px(HERO_GAPS.value)
    util.paint_lines(canvas, prep.lines, { x = rect.x, y = y, w = rect.w },
        { line_h = prep.sub_h, size = l.text.m, ink = "dark", align = "center" })
end

local fact = {}

function fact.measure(_, l)
    return l.px(FACT_HEIGHT)
end

function fact.paint(canvas, l, block, rect)
    local size = l.text.m
    local label_w = canvas:measure(block.label, l.text.s, false)
    local baseline = util.baseline(rect.y, rect.h, size)
    util.put(canvas, block.label, { x = rect.x, w = label_w, size = l.text.s, ink = "dark", baseline = baseline })
    local room = rect.w - label_w - l.px(FACT_GAP)
    util.put(canvas, block.value, { x = rect.x + rect.w - room, w = room, align = "right", size = size, bold = true,
        baseline = baseline })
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
text.hero = hero
text.fact = fact
text.stat = stat

return text
