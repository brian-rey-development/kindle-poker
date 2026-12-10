local geometry = require("poker/ui/draw/geometry")
local ink = require("poker/ui/draw/ink")
local typeset = require("poker/ui/draw/typeset")

local status = {}

local SIDE_PAD = 4
local COACH_BASELINES = { 16, 38, 58 }
local COACH_TEXT_LINES = 2
local PROMPT_LINES = 2
local PROMPT_LINE_HEIGHT = 28

local function centered(canvas, l, text, size, bold, shade)
    canvas:text(text, { x = l.status.x, w = l.status.w, align = "center",
        baseline = typeset.baseline_in(l.status, size), size = size, bold = bold, ink = shade })
end

local function draw_coach(canvas, l, coach)
    local box = l.status
    local width = box.w - 2 * l.px(SIDE_PAD)
    canvas:text(coach.numbers, { x = box.x + l.px(SIDE_PAD), w = width, align = "left",
        baseline = box.y + l.px(COACH_BASELINES[1]), size = l.text.s, bold = true, ink = ink.BLACK })
    if not coach.text then return end
    local lines = typeset.wrap(canvas, coach.text, l.text.s, false, width, COACH_TEXT_LINES)
    for index, line in ipairs(lines) do
        canvas:text(line, { x = box.x + l.px(SIDE_PAD), w = width, align = "left",
            baseline = box.y + l.px(COACH_BASELINES[index + 1]), size = l.text.s, bold = false, ink = ink.DARK })
    end
end

function status.draw_prompt(canvas, l, prompt)
    local width = l.status.w - 2 * l.px(SIDE_PAD)
    local lines = typeset.wrap(canvas, prompt, l.text.m, true, width, PROMPT_LINES)
    local block = (#lines - 1) * l.px(PROMPT_LINE_HEIGHT)
    local first = typeset.baseline_in(l.status, l.text.m) - geometry.half(block)
    for index, line in ipairs(lines) do
        canvas:text(line, { x = l.status.x, w = l.status.w, align = "center",
            baseline = first + (index - 1) * l.px(PROMPT_LINE_HEIGHT), size = l.text.m, bold = true, ink = ink.BLACK })
    end
end

function status.draw(canvas, l, model)
    local line = model.status
    if line and line.kind == "result" then
        centered(canvas, l, line.text, l.text.l, true, ink.BLACK)
    elseif line then
        centered(canvas, l, line.text, l.text.m, false, ink.DARK)
    elseif model.hero.coach then
        draw_coach(canvas, l, model.hero.coach)
    end
end

return status
