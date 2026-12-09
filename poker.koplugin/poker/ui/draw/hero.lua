local cards = require("poker/ui/draw/cards")
local ink = require("poker/ui/draw/ink")
local seats = require("poker/ui/draw/seats")
local typeset = require("poker/ui/draw/typeset")

local hero = {}

local BASELINES = { name = 22, stack = 64, committed = 96 }
local ACTIVE_RULE = 3
local IDLE_RULE = 1
local NAME_GAP = 10

local function draw_rule(canvas, l, model)
    local box = l.hero.rect
    local thickness = model.hero.to_act and l.px(ACTIVE_RULE) or math.max(1, l.px(IDLE_RULE))
    local shade = model.hero.to_act and ink.BLACK or ink.LIGHT
    canvas:fill({ x = l.left, y = box.y, w = l.content_width, h = thickness }, shade)
end

local function draw_badge(canvas, l, model, x, baseline_y)
    if not model.hero.is_button then return end
    local size = l.px(26)
    seats.draw_dealer(canvas, l, x, baseline_y - math.floor((typeset.cap(l.text.m) + size) / 2))
end

local function draw_info(canvas, l, model)
    local info, state = l.hero.info, model.hero
    local name_baseline = info.y + l.px(BASELINES.name)
    local used = canvas:text(state.name, { x = info.x, w = info.w, align = "left", baseline = name_baseline,
        size = l.text.m, bold = true, ink = ink.BLACK })
    draw_badge(canvas, l, model, info.x + used + l.px(NAME_GAP), name_baseline)
    canvas:text(state.stack_text, { x = info.x, w = info.w, align = "left", baseline = info.y + l.px(BASELINES.stack),
        size = l.text.l, bold = true, ink = ink.BLACK })
    if state.committed_text then
        canvas:text(state.committed_text, { x = info.x, w = info.w, align = "left",
            baseline = info.y + l.px(BASELINES.committed), size = l.text.s, bold = false, ink = ink.DARK })
    end
end

function hero.draw(canvas, l, model)
    draw_rule(canvas, l, model)
    cards.row(canvas, model.hero.cards, l.hero.cards, l.cards.hero)
    draw_info(canvas, l, model)
end

return hero
