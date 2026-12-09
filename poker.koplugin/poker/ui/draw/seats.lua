local cards = require("poker/ui/draw/cards")
local ink = require("poker/ui/draw/ink")
local typeset = require("poker/ui/draw/typeset")

local seats = {}

local PAD = 10
local BASELINES = { name = 25, stack = 53, action = 75 }
local DEALER_SIZE = 26
local DEALER_LETTER = "D"
local NAME_GAP = 8
local MIN_STYLE_WIDTH = 40
local TURN_BORDER = 2
local TURN_RADIUS = 8

function seats.draw_dealer(canvas, l, x, y)
    local size = l.px(DEALER_SIZE)
    local box = { x = x, y = y, w = size, h = size }
    canvas:round_fill(box, math.floor(size / 2), ink.BLACK)
    canvas:text(DEALER_LETTER, { x = x, w = size, align = "center", baseline = typeset.baseline_in(box, l.text.s),
        size = l.text.s, bold = true, ink = ink.WHITE })
end

local function text_ink(seat)
    return seat.status == "folded" and ink.MID or ink.BLACK
end

local function draw_style(canvas, l, box, seat, from_x, baseline)
    local room = box.x + box.w - l.px(PAD) - from_x
    if not seat.style or room < l.px(MIN_STYLE_WIDTH) then return from_x end
    local used = canvas:text(seat.style, { x = from_x, w = room, align = "left", baseline = baseline,
        size = l.text.s, bold = false, ink = ink.DARK })
    return from_x + used
end

local function draw_dealer_marker(canvas, l, box, seat, from_x, baseline)
    if not seat.is_button then return end
    local size = l.px(DEALER_SIZE)
    local x = math.min(from_x + l.px(NAME_GAP), box.x + box.w - l.px(PAD) - size)
    seats.draw_dealer(canvas, l, x, baseline - math.floor((typeset.cap(l.text.m) + size) / 2))
end

local function draw_name_row(canvas, l, box, seat)
    local pad = l.px(PAD)
    local baseline = box.y + l.px(BASELINES.name)
    local reserved = seat.is_button and l.px(DEALER_SIZE) + l.px(NAME_GAP) or 0
    local used = canvas:text(seat.name, { x = box.x + pad, w = box.w - 2 * pad - reserved, align = "left",
        baseline = baseline, size = l.text.m, bold = true, ink = text_ink(seat) })
    local after_name = box.x + pad + used
    local style_box = { x = box.x, w = box.w - reserved }
    local after_style = draw_style(canvas, l, style_box, seat, after_name + l.px(NAME_GAP), baseline)
    draw_dealer_marker(canvas, l, box, seat, math.max(after_name, after_style), baseline)
end

local function text_width(l, box, seat)
    local shown = seat.cards and l.mini_cards(box)[1] or nil
    local limit = shown and shown.x - l.px(NAME_GAP) or box.x + box.w - l.px(PAD)
    return limit - (box.x + l.px(PAD))
end

local function draw_stack_row(canvas, l, box, seat)
    local label = seat.out_text or seat.stack_text
    canvas:text(label, { x = box.x + l.px(PAD), w = text_width(l, box, seat), align = "left",
        baseline = box.y + l.px(BASELINES.stack), size = l.text.m, bold = false, ink = text_ink(seat) })
end

local function action_ink(seat, action)
    if seat.status == "folded" then return ink.MID end
    return action.fresh and ink.BLACK or ink.DARK
end

local function draw_action_row(canvas, l, box, seat)
    local action = seat.last_action
    if not action then return end
    canvas:text(action.text, { x = box.x + l.px(PAD), w = text_width(l, box, seat), align = "left",
        baseline = box.y + l.px(BASELINES.action), size = l.text.s, bold = action.fresh,
        ink = action_ink(seat, action) })
end

local function draw_showdown_cards(canvas, l, box, seat)
    if not seat.cards then return end
    cards.row(canvas, seat.cards, l.mini_cards(box), l.cards.mini)
end

function seats.draw(canvas, l, box, seat)
    draw_name_row(canvas, l, box, seat)
    draw_stack_row(canvas, l, box, seat)
    draw_action_row(canvas, l, box, seat)
    draw_showdown_cards(canvas, l, box, seat)
    if seat.to_act then
        canvas:frame(box, l.px(TURN_BORDER), l.px(TURN_RADIUS), ink.BLACK)
    end
end

return seats
