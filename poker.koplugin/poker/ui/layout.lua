local util = require("poker/core/util")

local layout = {}

local REF_WIDTH = 600
local MM_PER_INCH = 25.4
local MIN_TOUCH_MM = 9
local EVEN_WEIGHT = 1
local CARD_GAP = 8
local CARD_SIZES = {
    hero = { w = 92, h = 126, rank = 58, suit = 62, pad = 9, gap = 10 },
    board = { w = 80, h = 108, rank = 46, suit = 54, pad = 8, gap = CARD_GAP },
    mini = { w = 38, h = 52, rank = 22, suit = 20, pad = 4, gap = 4 },
    puzzle = { w = 72, h = 96, rank = 40, suit = 46, pad = 7, gap = CARD_GAP },
}
local CARD_BORDER = 2.5
local MIN_BORDER = 2
local CARD_RADIUS_RATIO = 0.1

layout.CARD_SIZES = CARD_SIZES

function layout.rect(x, y, w, h)
    return { x = x, y = y, w = w, h = h }
end

function layout.scaled(units, scale)
    return util.round(units * scale)
end

function layout.centered(outer, inner)
    return math.floor((outer - inner) / 2)
end

function layout.frame(width, height, ref_height, margin_units)
    local scale = math.min(width / REF_WIDTH, height / ref_height)
    local origin = layout.centered(width, REF_WIDTH * scale)
    local margin = layout.scaled(margin_units, scale)
    return {
        scale = scale, screen_width = width, origin = origin, left = origin + margin,
        width = layout.scaled(REF_WIDTH, scale) - 2 * margin,
        px = function(units) return layout.scaled(units, scale) end,
    }
end

function layout.text_metrics(sizes, scale)
    local out = {}
    for name, size in pairs(sizes) do out[name] = layout.scaled(size, scale) end
    return out
end

function layout.even(count)
    local weights = {}
    for index = 1, count do weights[index] = EVEN_WEIGHT end
    return weights
end

function layout.min_touch_px(dpi)
    return math.ceil(MIN_TOUCH_MM * dpi / MM_PER_INCH)
end

function layout.contains(box, x, y)
    return x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h
end

function layout.row(box, weights, gap)
    local total, cells = 0, {}
    for _, weight in ipairs(weights) do total = total + weight end
    local room = box.w - gap * (#weights - 1)
    local x = box.x
    for index, weight in ipairs(weights) do
        local right = index == #weights and box.x + box.w or x + math.floor(room * weight / total)
        cells[index] = layout.rect(x, box.y, right - x, box.h)
        x = right + gap
    end
    return cells
end

function layout.card_metrics(scale)
    local out = {}
    for kind, size in pairs(CARD_SIZES) do
        out[kind] = {
            w = layout.scaled(size.w, scale), h = layout.scaled(size.h, scale),
            rank = layout.scaled(size.rank, scale), suit = layout.scaled(size.suit, scale),
            pad = layout.scaled(size.pad, scale), gap = layout.scaled(size.gap, scale),
            border = math.max(MIN_BORDER, layout.scaled(CARD_BORDER, scale)),
            radius = layout.scaled(size.w * CARD_RADIUS_RATIO, scale),
        }
    end
    return out
end

return layout
