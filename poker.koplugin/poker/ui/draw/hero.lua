local cards = require("poker/ui/draw/cards")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local seat_states = require("poker/ui/seat_states")
local seats = require("poker/ui/draw/seats")

local hero = {}

local ACTIVE_RULE = 3

local function draw_rule(canvas, l, model)
    local box = l.hero.rect
    local thickness = model.hero.to_act and l.px(ACTIVE_RULE) or math.max(metrics.MIN_PX, l.px(metrics.HAIRLINE))
    local shade = model.hero.to_act and ink.BLACK or ink.LIGHT
    canvas:fill({ x = l.left, y = box.y, w = l.content_width, h = thickness }, shade)
end

function hero.draw(canvas, l, model)
    local state = model.hero
    draw_rule(canvas, l, model)
    cards.row(canvas, state.cards, l.hero.cards, l.cards.hero, state.state == seat_states.FOLDED)
    seats.plate(canvas, l, l.hero.info, state, seats.HERO_LOOK)
    seats.bet_chip(canvas, l, l.hero.bet, l.hero.toward, state.bet)
end

return hero
