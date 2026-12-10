local badges = require("poker/ui/draw/badges")
local cards = require("poker/ui/draw/cards")
local geometry = require("poker/ui/draw/geometry")
local glyphs = require("poker/ui/draw/glyphs")
local ink = require("poker/ui/draw/ink")
local util = require("poker/ui/draw/blocks/util")

local rows = {}

local ROW_MIN = 72
local ROW_PAD = 12
local TITLE_LINES = 2
local DETAIL_LINES = 2
local TRAIL_GAP = 16
local THUMB_SIZE = 56
local THUMB_GAP = 14
local CARD_GAP = 4
local CARDS_TRAIL = 12
local BADGE_GAP = 8
local CHEVRON_SIZE = 24
local CHEVRON_STROKE = 4
local CHEVRON_GAP = 14

local VARIANTS = {
    row = { detail = "detail", trail = "trail", align = "right" },
    chevron_row = { detail = "subtitle", trail = "value", align = "left", chevron = true },
}

local function chevron_room(l, variant)
    if not variant.chevron then return 0 end
    return geometry.half(l.px(CHEVRON_SIZE)) + l.px(CHEVRON_STROKE) + l.px(CHEVRON_GAP)
end

local function card_count(block)
    return block.cards and #block.cards or 0
end

local function lead_room(l, block)
    if block.portrait then return l.px(THUMB_SIZE + THUMB_GAP) end
    local count = card_count(block)
    if count == 0 then return 0 end
    return count * (l.cards.mini.w + l.px(CARD_GAP)) - l.px(CARD_GAP) + l.px(CARDS_TRAIL)
end

local function badge_room(canvas, l, block)
    if not block.badge then return 0 end
    return badges.size(canvas, l, block.badge) + l.px(BADGE_GAP)
end

local function title_room(canvas, l, block, variant, width)
    local trail = block[variant.trail]
    local trail_w = trail and canvas:measure(trail, l.text.m, true) or 0
    local gap = trail_w > 0 and trail_w + l.px(TRAIL_GAP) or 0
    return width - gap - chevron_room(l, variant) - badge_room(canvas, l, block), trail_w
end

local function row_height(l, block, content)
    local tall = card_count(block) > 0 and l.cards.mini.h + 2 * l.px(ROW_PAD) or 0
    return math.max(util.min_height(l, ROW_MIN), content + 2 * l.px(ROW_PAD), tall)
end

local function room_of(canvas, l, block, full_width, variant)
    local lead = lead_room(l, block)
    local width = full_width - lead
    local room, trail_w = title_room(canvas, l, block, variant, width)
    return { lead = lead, title_room = room, detail_room = width - chevron_room(l, variant), trail_w = trail_w }
end

local function measure(canvas, l, block, full_width, variant)
    local room = room_of(canvas, l, block, full_width, variant)
    local title = util.wrap(canvas, block.title, l.text.m, not block.dim, room.title_room, TITLE_LINES)
    local detail = block[variant.detail]
    local sub = detail and util.wrap(canvas, detail, l.text.s, false, room.detail_room, DETAIL_LINES) or {}
    local title_h, sub_h = util.line_height(l.text.m), util.line_height(l.text.s)
    local content = #title * title_h + #sub * sub_h
    return row_height(l, block, content), { title = title, sub = sub, title_h = title_h, sub_h = sub_h,
        content = content, title_room = room.title_room, lead = room.lead, trail_w = room.trail_w }
end

-- A text that fits its room whole is one line, which saves wrapping it word by word.
local function line_count(canvas, text, size, bold, width, max_lines)
    if not text:find("%S") then return 0 end
    if not text:find("\n", 1, true) and canvas:measure(text, size, bold) <= width then return 1 end
    return #util.wrap(canvas, text, size, bold, width, max_lines)
end

-- The height measure gives, without the lines a row only needs when it is painted.
local function height(canvas, l, block, full_width, variant)
    local room = room_of(canvas, l, block, full_width, variant)
    local detail = block[variant.detail]
    local sub = detail and line_count(canvas, detail, l.text.s, false, room.detail_room, DETAIL_LINES) or 0
    local title = line_count(canvas, block.title, l.text.m, not block.dim, room.title_room, TITLE_LINES)
    return row_height(l, block, title * util.line_height(l.text.m) + sub * util.line_height(l.text.s))
end

local function paint_thumb(canvas, l, block, rect)
    local id = util.portrait_of(canvas, block)
    if not id then return end
    local size = l.px(THUMB_SIZE)
    util.framed_image(canvas, l, "portrait", id,
        { x = rect.x, y = rect.y + geometry.centered(rect.h, size), w = size, h = size })
end

local function paint_cards(canvas, l, block, rect)
    local m = l.cards.mini
    local y = rect.y + geometry.centered(rect.h, m.h)
    local boxes = {}
    for index = 1, #block.cards do
        boxes[index] = { x = rect.x + (index - 1) * (m.w + l.px(CARD_GAP)), y = y, w = m.w, h = m.h }
    end
    cards.row(canvas, block.cards, boxes, m)
end

local function paint_lead(canvas, l, block, rect)
    if block.portrait then return paint_thumb(canvas, l, block, rect) end
    if card_count(block) > 0 then paint_cards(canvas, l, block, rect) end
end

local function paint_head(canvas, l, block, body, prep, variant)
    local shade, top = block.dim and "mid" or "black", body.top
    if block.badge then
        local _, badge_h = badges.size(canvas, l, block.badge)
        badges.draw(canvas, l, body.x, top + geometry.centered(prep.title_h, badge_h), block.badge, "solid")
    end
    util.paint_lines(canvas, prep.title, { x = body.x + badge_room(canvas, l, block), y = top, w = prep.title_room },
        { line_h = prep.title_h, size = l.text.m, bold = not block.dim, ink = shade })
    local trail = block[variant.trail]
    if not trail then return end
    util.put(canvas, trail, { x = body.x + body.w - chevron_room(l, variant) - prep.trail_w, w = prep.trail_w,
        align = variant.align, size = l.text.m, bold = true, ink = shade,
        baseline = util.baseline(top, prep.title_h, l.text.m) })
end

local function paint_chevron(canvas, l, block, rect)
    local size, stroke = l.px(CHEVRON_SIZE), l.px(CHEVRON_STROKE)
    glyphs.chevron(canvas, rect.x + rect.w - geometry.half(size) - stroke, rect.y + geometry.centered(rect.h, size),
        size, block.dim and ink.MID or ink.BLACK, stroke)
end

local function paint(canvas, l, block, rect, prep, variant)
    local top = rect.y + geometry.centered(rect.h, prep.content)
    local body = { x = rect.x + prep.lead, w = rect.w - prep.lead, top = top }
    paint_lead(canvas, l, block, rect)
    paint_head(canvas, l, block, body, prep, variant)
    util.paint_lines(canvas, prep.sub, { x = body.x, y = top + #prep.title * prep.title_h, w = body.w },
        { line_h = prep.sub_h, size = l.text.s, ink = block.dim and "mid" or "dark" })
    if variant.chevron then paint_chevron(canvas, l, block, rect) end
    util.hairline(canvas, l, rect.x, rect.y + rect.h - 1, rect.w)
end

local function controls(_, block, rect)
    if block.disabled or not (block.go or block.id) then return nil end
    return { { id = block.id, go = block.go, rect = rect } }
end

local function handler(variant)
    return {
        measure = function(canvas, l, block, width) return measure(canvas, l, block, width, variant) end,
        height = function(canvas, l, block, width) return height(canvas, l, block, width, variant) end,
        paint = function(canvas, l, block, rect, prep) paint(canvas, l, block, rect, prep, variant) end,
        controls = controls,
    }
end

rows.row = handler(VARIANTS.row)
rows.chevron_row = handler(VARIANTS.chevron_row)

return rows
