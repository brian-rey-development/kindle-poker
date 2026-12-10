local ink = require("poker/ui/draw/ink")
local util = require("poker/ui/draw/blocks/util")

local badges = {}

local PAD_X = 10
local PAD_Y = 3
local RADIUS = 6
local BORDER = 2
local TONES = {
    solid = { fill = ink.BLACK, text = ink.WHITE, edge = ink.BLACK },
    outline = { fill = ink.WHITE, text = ink.BLACK, edge = ink.BLACK },
    dim = { fill = ink.WHITE, text = ink.MID, edge = ink.MID },
}

function badges.size(canvas, l, text)
    local w = canvas:measure(text, l.text.s, true) + 2 * l.px(PAD_X)
    return w, util.line_height(l.text.s) + 2 * l.px(PAD_Y)
end

function badges.draw(canvas, l, x, y, text, tone)
    local look = TONES[tone or "outline"]
    local w, h = badges.size(canvas, l, text)
    local border, radius = l.px(BORDER), l.px(RADIUS)
    canvas:round_fill({ x = x, y = y, w = w, h = h }, radius, look.edge)
    canvas:round_fill({ x = x + border, y = y + border, w = w - 2 * border, h = h - 2 * border },
        math.max(radius - border, 0), look.fill)
    canvas:text(text, { x = x, w = w, align = "center", baseline = util.baseline(y, h, l.text.s), size = l.text.s,
        bold = true, ink = look.text })
    return w, h
end

function badges.position(canvas, l, x, y, label)
    return badges.draw(canvas, l, x, y, label, "solid")
end

function badges.chip(canvas, l, x, y, label, tone)
    return badges.draw(canvas, l, x, y, label, tone or "outline")
end

return badges
