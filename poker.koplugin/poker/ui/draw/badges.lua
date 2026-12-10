local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local badges = {}

local PAD_X = 10
local PAD_Y = 3
local BADGE_RADIUS = 6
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
    local border, radius = l.px(metrics.BORDER), l.px(BADGE_RADIUS)
    util.bordered(canvas, { x = x, y = y, w = w, h = h }, radius, border, look.edge, look.fill)
    canvas:text(text, { x = x, w = w, align = "center", baseline = util.baseline(y, h, l.text.s), size = l.text.s,
        bold = true, ink = look.text })
    return w, h
end

return badges
