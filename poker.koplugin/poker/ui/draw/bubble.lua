local ink = require("poker/ui/draw/ink")
local layout = require("poker/ui/layout")
local typeset = require("poker/ui/draw/typeset")
local util = require("poker/ui/draw/blocks/util")

local bubble = {}

local BORDER = 2
local RADIUS = 8
local PAD = 12
local ENTRY_GAP = 10
local POINTER_H = 12
local POINTER_HALF = 11
local POINTER_INSET = 14
local SINGLE_WIDTH = 340
local MAX_LINES = 3
local LOWER_HALF = 0.5
local POINTER_SKIN = 1.5

local function entry_for(model, label)
    for _, entry in ipairs(model.labels.positions) do
        if entry.label == label then return entry end
    end
    return nil
end

function bubble.hit(l, model, x, y)
    for index, seat in ipairs(model.seats) do
        if seat.position and layout.contains(l.seat_parts[index].badge, x, y) then
            return { kind = "seat", index = index }
        end
    end
    if model.hero.position and layout.contains(l.hero.badge, x, y) then return { kind = "hero" } end
    return nil
end

local function arranged(canvas, l, entries, title_size, body_size, width)
    local items, height = {}, 2 * l.px(PAD)
    for index, entry in ipairs(entries) do
        local lines = typeset.wrap(canvas, entry.text, body_size, false, width - 2 * l.px(PAD), MAX_LINES)
        items[index] = { title = entry.title, lines = lines }
        height = height + util.line_height(title_size) + #lines * util.line_height(body_size)
    end
    return items, height + (#entries - 1) * l.px(ENTRY_GAP)
end

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function place(l, width, height, anchor, below)
    local pointer_h = l.px(POINTER_H)
    local x = clamp(anchor.x - l.px(PAD), l.left, l.left + l.content_width - width)
    local y = below and anchor.y + pointer_h or anchor.y - pointer_h - height
    local pointer_x = clamp(anchor.x, x + l.px(POINTER_INSET), x + width - l.px(POINTER_INSET))
    local rect = { x = x, y = y, w = width, h = height }
    local top = below and y - pointer_h or y
    local bounds = { x = x, y = top, w = width, h = height + pointer_h }
    return rect, bounds, { x = pointer_x, apex = anchor.y, below = below }
end

local function anchor_of(l, request, model)
    if request.kind == "all" then
        local center = l.help.x + math.floor(l.help.w / 2)
        return { x = center, y = l.header.h }, true
    end
    local box, badge, label
    if request.kind == "hero" then
        box, badge, label = l.hero.info, l.hero.badge, model.hero.position
    else
        local parts = l.seat_parts[request.index]
        box, badge, label = parts.box, parts.badge, model.seats[request.index].position
    end
    local below = box.y + box.h / 2 < l.height * LOWER_HALF
    local x = badge.x + math.floor(badge.w / 2)
    return { x = x, y = below and box.y + box.h or box.y, label = label }, below
end

function bubble.build(canvas, l, model, request)
    local anchor, below = anchor_of(l, request, model)
    local all = request.kind == "all"
    local entries = all and model.labels.positions or { entry_for(model, anchor.label) }
    local title_size, body_size = l.text.m, all and l.text.s or l.text.m
    local width = all and l.content_width or math.min(l.px(SINGLE_WIDTH), l.content_width)
    local items, height = arranged(canvas, l, entries, title_size, body_size, width)
    local rect, bounds, pointer = place(l, width, height, anchor, below)
    return { rect = rect, bounds = bounds, pointer = pointer, items = items, title_size = title_size,
        body_size = body_size }
end

local function triangle(canvas, pointer, rows, half_at, shade)
    for row = 0, rows - 1 do
        local half = half_at(row)
        local y = pointer.below and pointer.apex + row or pointer.apex - row - 1
        if half > 0 then canvas:fill({ x = pointer.x - half, y = y, w = 2 * half, h = 1 }, shade) end
    end
end

local function draw_pointer(canvas, l, built)
    local pointer, rows, border = built.pointer, l.px(POINTER_H), l.px(BORDER)
    local half = l.px(POINTER_HALF)
    local skin = math.floor(border * POINTER_SKIN)
    triangle(canvas, pointer, rows, function(row) return math.floor(half * (row + 1) / rows) end, ink.BLACK)
    triangle(canvas, pointer, rows + border, function(row)
        return math.max(math.floor(half * math.min(row + 1, rows) / rows) - skin, 0)
    end, ink.WHITE)
end

local function draw_items(canvas, l, built)
    local rect, y = built.rect, built.rect.y + l.px(PAD)
    local x, width = rect.x + l.px(PAD), rect.w - 2 * l.px(PAD)
    for _, item in ipairs(built.items) do
        local title_h = util.line_height(built.title_size)
        util.put(canvas, item.title, { x = x, w = width, baseline = util.baseline(y, title_h, built.title_size),
            size = built.title_size, bold = true })
        y = y + title_h
        for _, line in ipairs(item.lines) do
            local line_h = util.line_height(built.body_size)
            util.put(canvas, line, { x = x, w = width, baseline = util.baseline(y, line_h, built.body_size),
                size = built.body_size, ink = "dark" })
            y = y + line_h
        end
        y = y + l.px(ENTRY_GAP)
    end
end

function bubble.draw(canvas, l, built)
    local rect, border, radius = built.rect, l.px(BORDER), l.px(RADIUS)
    canvas:round_fill(rect, radius, ink.BLACK)
    canvas:round_fill({ x = rect.x + border, y = rect.y + border, w = rect.w - 2 * border, h = rect.h - 2 * border },
        math.max(radius - border, 0), ink.WHITE)
    draw_pointer(canvas, l, built)
    draw_items(canvas, l, built)
end

return bubble
