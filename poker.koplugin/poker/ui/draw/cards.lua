local card_math = require("poker/core/cards")
local format = require("poker/ui/format")
local ink = require("poker/ui/draw/ink")
local typeset = require("poker/ui/draw/typeset")

local cards = {}

local EMPTY_BORDER_RATIO = 0.5

local function inset(box, amount)
    return { x = box.x + amount, y = box.y + amount, w = box.w - 2 * amount, h = box.h - 2 * amount }
end

local function paint_body(canvas, box, metrics, edge)
    canvas:round_fill(box, metrics.radius, edge)
    canvas:round_fill(inset(box, metrics.border), math.max(metrics.radius - metrics.border, 0), ink.WHITE)
end

function cards.face_up(canvas, card, box, metrics, muted)
    paint_body(canvas, box, metrics, muted and ink.MID or ink.BLACK)
    canvas:text(format.rank_label(card), {
        x = box.x + metrics.pad, w = box.w - 2 * metrics.pad, align = "left",
        baseline = box.y + metrics.pad + typeset.cap(metrics.rank), size = metrics.rank, bold = true,
        ink = muted and ink.MID or ink.BLACK,
    })
    canvas:suit(card_math.suit(card), box.x + box.w - metrics.pad - metrics.suit,
        box.y + box.h - metrics.pad - metrics.suit, metrics.suit)
end

function cards.empty(canvas, box, metrics)
    local thickness = math.max(1, math.floor(metrics.border * EMPTY_BORDER_RATIO))
    canvas:frame(box, thickness, metrics.radius, ink.LIGHT)
end

function cards.row(canvas, list, boxes, metrics, muted)
    for index, box in ipairs(boxes) do
        if list[index] then
            cards.face_up(canvas, list[index], box, metrics, muted)
        else
            cards.empty(canvas, box, metrics)
        end
    end
end

return cards
