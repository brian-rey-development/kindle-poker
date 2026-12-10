local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local util = require("poker/ui/draw/blocks/util")
local core_util = require("poker/core/util")

local gauge = {}

local HEAD_GAP = 6
local PILL_HEIGHT = 16
local PILL_BORDER = 2
local PILL_NOTE_GAP = 6
local PILL_TAIL = 12
local MIN_FILL = 0.02
local SEGMENTS = 20
local SEGMENT_GAP = 4
local SEGMENT_HEIGHT = 12
local SEGMENT_NOTE_GAP = 8
local SEGMENT_TAIL = 8
local NOTE_LINES = 3

local function share_of(ratio)
    return core_util.clamp(ratio or 0, MIN_FILL, 1)
end

local function paint_pill(canvas, l, rect, block)
    local ratio, border = block.ratio, l.px(PILL_BORDER)
    util.bordered(canvas, rect, geometry.half(rect.h), border, ink.BLACK, ink.WHITE)
    local inner = util.inset(rect, border)
    if ratio <= 0 then return end
    local fill = { x = inner.x, y = inner.y, w = math.max(math.floor(inner.w * share_of(ratio)), inner.h),
        h = inner.h }
    canvas:round_fill(fill, geometry.half(fill.h), ink.BLACK)
end

-- A block with a count draws one segment per step, so a stepper matches its "n of count" label.
local function paint_segments(canvas, l, rect, block)
    local count, gap = block.count or SEGMENTS, l.px(SEGMENT_GAP)
    local cell = math.floor((rect.w - gap * (count - 1)) / count)
    local filled = core_util.round(block.ratio * count)
    for index = 0, count - 1 do
        local shade = index < filled and ink.BLACK or ink.LIGHT
        canvas:fill({ x = rect.x + index * (cell + gap), y = rect.y, w = cell, h = rect.h }, shade)
    end
end

local VARIANTS = {
    bar = { track = PILL_HEIGHT, note_gap = PILL_NOTE_GAP, tail = PILL_TAIL, label_ink = "dark",
        paint_track = paint_pill },
    segments = { track = SEGMENT_HEIGHT, note_gap = SEGMENT_NOTE_GAP, tail = SEGMENT_TAIL, label_ink = "black",
        paint_track = paint_segments },
}

local function measure(canvas, l, block, width, variant)
    local head = block.label and util.line_height(l.text.m) + l.px(HEAD_GAP) or 0
    local line_h = util.line_height(l.text.s)
    local lines = block.note and util.wrap(canvas, block.note, l.text.s, false, width, NOTE_LINES) or {}
    local note = #lines > 0 and l.px(variant.note_gap) + #lines * line_h or 0
    return head + l.px(variant.track) + note + l.px(variant.tail), { lines = lines, line_h = line_h }
end

local function paint_head(canvas, l, block, rect, variant)
    local line_h = util.line_height(l.text.m)
    local baseline = util.baseline(rect.y, line_h, l.text.m)
    util.put(canvas, block.label, { x = rect.x, w = rect.w, size = l.text.m, ink = variant.label_ink,
        baseline = baseline })
    util.put(canvas, block.value_text, { x = rect.x, w = rect.w, align = "right", size = l.text.m, bold = true,
        baseline = baseline })
    return rect.y + line_h + l.px(HEAD_GAP)
end

local function paint(canvas, l, block, rect, prep, variant)
    local top = block.label and paint_head(canvas, l, block, rect, variant) or rect.y
    local track = { x = rect.x, y = top, w = rect.w, h = l.px(variant.track) }
    variant.paint_track(canvas, l, track, block)
    local note = { x = rect.x, y = top + track.h + l.px(variant.note_gap), w = rect.w }
    util.paint_lines(canvas, prep.lines, note, { line_h = prep.line_h, size = l.text.s, ink = "dark" })
end

local function handler(variant)
    return {
        measure = function(canvas, l, block, width) return measure(canvas, l, block, width, variant) end,
        paint = function(canvas, l, block, rect, prep) paint(canvas, l, block, rect, prep, variant) end,
    }
end

gauge.bar = handler(VARIANTS.bar)
gauge.segments = handler(VARIANTS.segments)

return gauge
