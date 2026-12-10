local buttons = require("poker/ui/draw/buttons")
local cards = require("poker/ui/draw/cards")
local hero = require("poker/ui/draw/hero")
local ink = require("poker/ui/draw/ink")
local pot = require("poker/ui/draw/pot")
local seats = require("poker/ui/draw/seats")
local status = require("poker/ui/draw/status")
local typeset = require("poker/ui/draw/typeset")

local table_view = {}

local HEADER_RULE = 1
local HEADER_PAD = 16

local FIELD_BASELINES = { main = 19, field = 40 }

local function header_lines(canvas, l, header, width)
    if not header.field_text then
        canvas:text(header.text, { x = l.left, w = width, align = "left", size = l.text.m, ink = ink.DARK,
            baseline = typeset.baseline_in(l.header, l.text.m) })
        return
    end
    canvas:text(header.text, { x = l.left, w = width, align = "left", size = l.text.s, ink = ink.DARK,
        baseline = l.px(FIELD_BASELINES.main) })
    canvas:text(header.field_text, { x = l.left, w = width, align = "left", size = l.text.m, bold = true,
        ink = ink.BLACK, baseline = l.px(FIELD_BASELINES.field) })
end

local function draw_header(canvas, l, model)
    header_lines(canvas, l, model.header, l.menu.x - l.left)
    local thickness = math.max(1, l.px(HEADER_RULE))
    canvas:fill({ x = l.left, y = l.header.h - thickness, w = l.content_width, h = thickness }, ink.LIGHT)
end

local function draw_menu(canvas, l, control)
    canvas:text(control.label, { x = control.rect.x, w = control.rect.w - l.px(HEADER_PAD), align = "right",
        baseline = typeset.baseline_in(control.rect, l.text.m), size = l.text.m, bold = true, ink = ink.BLACK })
end

local function draw_controls(canvas, l, list)
    for _, control in ipairs(list) do
        if control.style == "text" then
            draw_menu(canvas, l, control)
        else
            buttons.draw(canvas, l, control)
        end
    end
end

local function draw_table(canvas, l, model)
    for index, seat in ipairs(model.seats) do
        seats.draw(canvas, l, l.seats[index], seat)
    end
    cards.row(canvas, model.board, l.board, l.cards.board)
    pot.draw(canvas, l, model)
    hero.draw(canvas, l, model)
end

function table_view.paint(canvas, l, model, state, list)
    canvas:fill({ x = 0, y = 0, w = l.width, h = l.height }, ink.WHITE)
    draw_header(canvas, l, model)
    draw_table(canvas, l, model)
    if state.mode == "confirm" then
        status.draw_prompt(canvas, l, state.confirm.prompt)
    elseif state.mode ~= "sizing" then
        status.draw(canvas, l, model)
    end
    draw_controls(canvas, l, list)
end

return table_view
