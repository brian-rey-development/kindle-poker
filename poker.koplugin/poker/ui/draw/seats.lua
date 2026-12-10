local badges = require("poker/ui/draw/badges")
local cards = require("poker/ui/draw/cards")
local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local table_layout = require("poker/ui/table_layout")
local metrics = require("poker/ui/draw/metrics")
local seat_states = require("poker/ui/seat_states")
local typeset = require("poker/ui/draw/typeset")
local util = require("poker/ui/draw/blocks/util")

local seats = {}

local PAD = 10
local GAP = 8
local MARKER_SIZE = 14
local MARKER_DEPTH = 0.72
local ALL_IN_BORDER = 3
local TO_ACT_BORDER = 4
local STYLES = {
    [seat_states.ACTIVE] = {
        border = 2, edge = ink.DARK, text = ink.BLACK, body = ink.BLACK, badge = "solid", chip = "outline",
    },
    [seat_states.ALL_IN] = {
        border = ALL_IN_BORDER, edge = ink.BLACK, text = ink.BLACK, body = ink.BLACK, badge = "solid", chip = "solid",
    },
    [seat_states.TO_ACT] = {
        border = TO_ACT_BORDER, edge = ink.BLACK, text = ink.WHITE, body = ink.BLACK, badge = "outline",
        chip = "outline",
    },
    [seat_states.FOLDED] = {
        border = 2, edge = ink.LIGHT, text = ink.MID, body = ink.MID, badge = "dim", chip = "dim",
    },
    [seat_states.OUT] = { border = 1, edge = ink.LIGHT, text = ink.MID, body = ink.MID, badge = "dim", chip = "dim" },
}
local SEAT_LOOK = { header = table_layout.PLATE_HEADER, name = "m", stack = "m" }
local HERO_LOOK = { header = table_layout.HERO_HEADER, name = "m", stack = "l" }

seats.SEAT_LOOK, seats.HERO_LOOK = SEAT_LOOK, HERO_LOOK

local function paint_frame(canvas, l, box, look, inverted, header_h)
    local border, radius = l.px(look.border), l.px(metrics.RADIUS)
    util.bordered(canvas, box, radius, border, look.edge, ink.WHITE)
    if not inverted then return end
    canvas:round_fill({ x = box.x, y = box.y, w = box.w, h = 2 * radius }, radius, ink.BLACK)
    canvas:fill({ x = box.x, y = box.y + radius, w = box.w, h = header_h - radius }, ink.BLACK)
end

local function draw_marker(canvas, l, x, cy)
    local size = l.px(MARKER_SIZE)
    local depth = math.floor(size * MARKER_DEPTH)
    for row = 0, size - 1 do
        local offset = math.abs(row - (size - 1) / 2) / (size / 2)
        local width = math.max(metrics.MIN_PX, math.floor(depth * (1 - offset)))
        canvas:fill({ x = x, y = cy - geometry.half(size) + row, w = width, h = metrics.SCANLINE }, ink.WHITE)
    end
    return size
end

local function right_limit(l, box, shown)
    local limit = box.x + box.w - l.px(PAD)
    if shown then limit = math.min(limit, l.mini_cards(box)[1].x - l.px(GAP)) end
    return limit
end

local function draw_badge(canvas, l, band, x, model)
    local _, height = badges.size(canvas, l, model.position)
    local used = badges.draw(canvas, l, x, band.y + geometry.centered(band.h, height), model.position,
        STYLES[model.state].badge)
    return x + used + l.px(GAP)
end

local function header_text(canvas, l, box, model, look, header_h, shown)
    local band = { x = box.x, y = box.y, w = box.w, h = header_h }
    local x = box.x + l.px(PAD)
    if model.position then x = draw_badge(canvas, l, band, x, model) end
    local turn = model.state == seat_states.TO_ACT
    local right = right_limit(l, box, shown) - (turn and l.px(MARKER_SIZE) + l.px(GAP) or 0)
    local size = l.text[look.name]
    canvas:text(model.name, { x = x, w = right - x, align = "left", baseline = typeset.baseline_in(band, size),
        size = size, bold = true, ink = STYLES[model.state].text })
    if turn then
        draw_marker(canvas, l, box.x + box.w - l.px(PAD) - l.px(MARKER_SIZE), band.y + geometry.half(band.h))
    end
end

local function draw_state_chip(canvas, l, box, body, model)
    local width, height = badges.size(canvas, l, model.state_text)
    local x = box.x + box.w - l.px(PAD) - width
    badges.draw(canvas, l, x, body.y + geometry.centered(body.h, height), model.state_text,
        STYLES[model.state].chip)
    return width + l.px(GAP)
end

local function body_text(canvas, l, box, model, look, header_h, shown)
    local body = { x = box.x, y = box.y + header_h, w = box.w, h = box.h - header_h }
    local chip_w = 0
    if model.state_text and model.state ~= seat_states.OUT and not shown then
        chip_w = draw_state_chip(canvas, l, box, body, model)
    end
    local x = box.x + l.px(PAD)
    local label = model.state == seat_states.OUT and model.state_text or model.stack_text
    local size = l.text[look.stack]
    canvas:text(label, { x = x, w = right_limit(l, box, shown) - x - chip_w, align = "left",
        baseline = typeset.baseline_in(body, size), size = size, bold = model.state ~= seat_states.OUT,
        ink = STYLES[model.state].body })
end

function seats.plate(canvas, l, box, model, look, shown)
    local header_h = l.px(look.header)
    paint_frame(canvas, l, box, STYLES[model.state], model.state == seat_states.TO_ACT, header_h)
    header_text(canvas, l, box, model, look, header_h, shown)
    body_text(canvas, l, box, model, look, header_h, shown)
    if shown then cards.row(canvas, shown, l.mini_cards(box), l.cards.mini) end
end

local function chip_tone(bet)
    if bet.check or bet.folded then return "dim" end
    return bet.fresh and "solid" or "outline"
end

local function chip_x(rect, width, toward)
    if toward == "right" then return rect.x + rect.w - width end
    if toward == "left" then return rect.x end
    return rect.x + geometry.centered(rect.w, width)
end

function seats.bet_chip(canvas, l, rect, toward, bet)
    if not bet then return end
    local text = bet.text
    if badges.size(canvas, l, text) > rect.w and bet.amount_text then text = bet.amount_text end
    local width = badges.size(canvas, l, text)
    badges.draw(canvas, l, chip_x(rect, width, toward), rect.y, text, chip_tone(bet))
end

function seats.draw(canvas, l, index, model)
    local parts = l.seat_parts[index]
    seats.plate(canvas, l, parts.box, model, SEAT_LOOK, model.cards)
    seats.bet_chip(canvas, l, parts.bet, parts.toward, model.bet)
end

return seats
