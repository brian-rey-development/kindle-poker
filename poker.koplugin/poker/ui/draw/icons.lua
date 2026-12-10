local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local layout = require("poker/ui/layout")
local metrics = require("poker/ui/draw/metrics")

local icons = {}

local ROOF_HEIGHT = 0.42
local WALL_INSET = 0.14
local DOOR_WIDTH = 0.2
local DOOR_TOP = 0.62
local HEAD_SIZE = 0.4
local SHOULDER_TOP = 0.54
local SHOULDER_RADIUS_X = 0.4
local SHOULDER_RADIUS_Y = 0.36
local PAGE_TOP = 0.16
local PAGE_HEIGHT = 0.7
local PAGE_GAP = 0.04
local DOT_SIZE = 0.17
local DOT_COUNT = 3
local ARROW_HEAD = 0.55

local scaled = layout.scaled

function icons.chevron(canvas, x, y, size, stroke, shade)
    local half = geometry.half(size)
    for row = 0, size - 1 do
        local offset = row < half and row or size - 1 - row
        canvas:fill({ x = x + offset, y = y + row, w = stroke, h = metrics.SCANLINE }, shade)
    end
end

function icons.house(canvas, x, y, size, stroke, shade)
    local half, roof = geometry.half(size), scaled(size, ROOF_HEIGHT)
    for row = 0, roof - 1 do
        local reach = math.floor(row * half / roof)
        canvas:fill({ x = x + half - reach - 1, y = y + row, w = stroke, h = metrics.SCANLINE }, shade)
        canvas:fill({ x = x + half + reach - stroke + 1, y = y + row, w = stroke, h = metrics.SCANLINE }, shade)
    end
    local inset, wall_h = scaled(size, WALL_INSET), size - roof
    canvas:fill({ x = x + inset, y = y + roof, w = stroke, h = wall_h }, shade)
    canvas:fill({ x = x + size - inset - stroke, y = y + roof, w = stroke, h = wall_h }, shade)
    canvas:fill({ x = x + inset, y = y + size - stroke, w = size - 2 * inset, h = stroke }, shade)
    local door = scaled(size, DOOR_WIDTH)
    canvas:frame({ x = x + half - geometry.half(door), y = y + scaled(size, DOOR_TOP), w = door,
        h = size - scaled(size, DOOR_TOP) }, stroke, 0, shade)
end

local function arc_rows(canvas, cx, top, rx, ry, stroke, shade)
    local previous = 0
    for row = 0, ry do
        local ratio = (ry - row) / ry
        local reach = math.floor(rx * math.sqrt(1 - ratio * ratio))
        local width = math.max(stroke, reach - previous + 1)
        canvas:fill({ x = cx - reach, y = top + row, w = width, h = metrics.SCANLINE }, shade)
        canvas:fill({ x = cx + reach - width, y = top + row, w = width, h = metrics.SCANLINE }, shade)
        previous = reach
    end
end

function icons.person(canvas, x, y, size, stroke, shade)
    local cx, head = x + geometry.half(size), scaled(size, HEAD_SIZE)
    canvas:frame({ x = cx - geometry.half(head), y = y, w = head, h = head }, stroke, geometry.half(head), shade)
    local top, rx, ry = y + scaled(size, SHOULDER_TOP), scaled(size, SHOULDER_RADIUS_X), scaled(size, SHOULDER_RADIUS_Y)
    arc_rows(canvas, cx, top, rx, ry, stroke, shade)
    canvas:fill({ x = cx - rx, y = y + size - stroke, w = 2 * rx, h = stroke }, shade)
    canvas:fill({ x = cx - rx, y = top + ry, w = stroke, h = y + size - top - ry }, shade)
    canvas:fill({ x = cx + rx - stroke, y = top + ry, w = stroke, h = y + size - top - ry }, shade)
end

function icons.book(canvas, x, y, size, stroke, shade)
    local half, gap = geometry.half(size), scaled(size, PAGE_GAP)
    local top, height = y + scaled(size, PAGE_TOP), scaled(size, PAGE_HEIGHT)
    canvas:frame({ x = x, y = top, w = half - gap, h = height }, stroke, 0, shade)
    canvas:frame({ x = x + half + gap, y = top, w = half - gap, h = height }, stroke, 0, shade)
    canvas:fill({ x = x + half - geometry.half(stroke), y = top + stroke, w = stroke, h = height - stroke }, shade)
end

function icons.dots(canvas, x, y, size, _, shade)
    local dot = math.max(scaled(size, DOT_SIZE), metrics.MIN_STROKE)
    local step = geometry.centered(size, dot)
    for index = 0, DOT_COUNT - 1 do
        canvas:round_fill({ x = x + index * step, y = y + geometry.centered(size, dot), w = dot, h = dot },
            geometry.half(dot), shade)
    end
end

function icons.arrow_out(canvas, x, y, size, stroke, shade)
    for step = 0, size - 1 do
        canvas:fill({ x = x + step, y = y + size - 1 - step, w = stroke, h = stroke }, shade or ink.BLACK)
    end
    local head = scaled(size, ARROW_HEAD)
    canvas:fill({ x = x + size - head, y = y, w = head, h = stroke }, shade or ink.BLACK)
    canvas:fill({ x = x + size - stroke, y = y, w = stroke, h = head }, shade or ink.BLACK)
end

return icons
