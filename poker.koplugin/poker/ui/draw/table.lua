local bubble = require("poker/ui/draw/bubble")
local buttons = require("poker/ui/draw/buttons")
local cards = require("poker/ui/draw/cards")
local geometry = require("poker/ui/draw/geometry")
local hero = require("poker/ui/draw/hero")
local ink = require("poker/ui/draw/ink")
local metrics = require("poker/ui/draw/metrics")
local pot = require("poker/ui/draw/pot")
local seats = require("poker/ui/draw/seats")
local status = require("poker/ui/draw/status")
local typeset = require("poker/ui/draw/typeset")

local table_view = {}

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
    header_lines(canvas, l, model.header, l.help.x - l.left)
    local thickness = math.max(metrics.MIN_PX, l.px(metrics.HAIRLINE))
    canvas:fill({ x = l.left, y = l.header.h - thickness, w = l.content_width, h = thickness }, ink.LIGHT)
end

local HELP_CIRCLE = 30
local HELP_FRAME = 2

local function draw_help(canvas, l, control)
    local size = l.px(HELP_CIRCLE)
    local box = { x = control.rect.x + geometry.centered(control.rect.w, size),
        y = l.header.y + geometry.centered(l.header.h, size), w = size, h = size }
    canvas:frame(box, l.px(HELP_FRAME), geometry.half(size), ink.DARK)
    canvas:text(control.label, { x = box.x, w = size, align = "center",
        baseline = typeset.baseline_in(box, l.text.m), size = l.text.m, bold = true, ink = ink.BLACK })
end

local function draw_menu(canvas, l, control)
    if control.id == "help" then return draw_help(canvas, l, control) end
    canvas:text(control.label, { x = control.rect.x, w = control.rect.w - l.px(HEADER_PAD), align = "right",
        baseline = typeset.baseline_in(l.header, l.text.m), size = l.text.m, bold = true, ink = ink.BLACK })
end

local function intersects(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function draw_controls(canvas, l, list, area)
    for _, control in ipairs(list) do
        if intersects(control.rect, area) then
            if control.style == "text" then
                draw_menu(canvas, l, control)
            else
                buttons.draw(canvas, l, control)
            end
        end
    end
end

local function draw_bottom(canvas, l, model, state)
    if state.mode == "confirm" then
        status.draw_prompt(canvas, l, state.confirm.prompt)
    elseif state.mode ~= "sizing" then
        status.draw(canvas, l, model)
    end
end

function table_view.zone_rect(l, zone)
    local index = zone:match("^seat:(%d+)$")
    if index then return l.seats[tonumber(index)] end
    if zone == "board" then
        local first, last = l.board[1], l.board[#l.board]
        return { x = first.x, y = first.y, w = last.x + last.w - first.x, h = first.h }
    end
    local rects = { header = l.header, pot = l.pot, hero = l.hero.rect, bottom = l.zone }
    return rects[zone]
end

local function zone_painters(l, model, state)
    local list = { { "header", function(canvas) draw_header(canvas, l, model) end } }
    for index, seat in ipairs(model.seats) do
        list[#list + 1] = { "seat:" .. index, function(canvas) seats.draw(canvas, l, index, seat) end }
    end
    list[#list + 1] = { "board", function(canvas) cards.row(canvas, model.board, l.board, l.cards.board) end }
    list[#list + 1] = { "pot", function(canvas) pot.draw(canvas, l, model) end }
    list[#list + 1] = { "hero", function(canvas) hero.draw(canvas, l, model) end }
    list[#list + 1] = { "bottom", function(canvas) draw_bottom(canvas, l, model, state) end }
    return list
end

function table_view.paint(canvas, l, model, state, list, clip, open_bubble)
    local area = clip or { x = 0, y = 0, w = l.width, h = l.height }
    canvas:fill(area, ink.WHITE)
    for _, painter in ipairs(zone_painters(l, model, state)) do
        if intersects(table_view.zone_rect(l, painter[1]), area) then painter[2](canvas) end
    end
    draw_controls(canvas, l, list, area)
    if open_bubble and intersects(open_bubble.bounds, area) then bubble.draw(canvas, l, open_bubble) end
end

return table_view
