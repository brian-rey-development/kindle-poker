local buttons = require("poker/ui/draw/buttons")
local layout = require("poker/ui/layout")
local util = require("poker/ui/draw/blocks/util")

local input = {}

local BUTTON_HEIGHT = 72
local STEP_WIDTH = 96
local STEP_SUB_GAP = 6
local STEP_PAD = 12

function input.row_controls(l, specs, rect)
    local weights = {}
    for index, spec in ipairs(specs) do weights[index] = spec.weight or 1 end
    local cells = layout.row(rect, weights, l.gap)
    local out = {}
    for index, spec in ipairs(specs) do
        out[index] = { id = spec.id, go = spec.go, rect = cells[index], label = spec.label, detail = spec.detail,
            style = spec.style or "outline", compact = spec.size ~= "l", disabled = spec.disabled }
    end
    return out
end

function input.paint_controls(canvas, l, list)
    for _, control in ipairs(list) do buttons.draw(canvas, l, control) end
end

local button = {}

function button.measure(_, l)
    return util.min_height(l, BUTTON_HEIGHT)
end

function button.controls(l, block, rect)
    return input.row_controls(l, { block }, rect)
end

function button.paint(canvas, l, block, rect)
    input.paint_controls(canvas, l, button.controls(l, block, rect))
end

local button_row = {}

function button_row.measure(_, l)
    return util.min_height(l, BUTTON_HEIGHT)
end

function button_row.controls(l, block, rect)
    return input.row_controls(l, block.buttons, rect)
end

function button_row.paint(canvas, l, block, rect)
    input.paint_controls(canvas, l, button_row.controls(l, block, rect))
end

local stepper = {}

local function step_height(l)
    return util.min_height(l, BUTTON_HEIGHT)
end

function stepper.measure(_, l, block)
    local h = step_height(l)
    if block.sub then h = h + l.px(STEP_SUB_GAP) + util.line_height(l.text.s) end
    return h + l.px(STEP_PAD)
end

local function step_rects(l, rect)
    local w, h = l.px(STEP_WIDTH), step_height(l)
    return { x = rect.x, y = rect.y, w = w, h = h }, { x = rect.x + rect.w - w, y = rect.y, w = w, h = h }
end

function stepper.controls(l, block, rect)
    local minus, plus = step_rects(l, rect)
    return {
        { id = block.minus.id, rect = minus, glyph = "minus", style = "outline", disabled = block.minus.disabled },
        { id = block.plus.id, rect = plus, glyph = "plus", style = "outline", disabled = block.plus.disabled },
    }
end

function stepper.paint(canvas, l, block, rect)
    local minus, plus = step_rects(l, rect)
    input.paint_controls(canvas, l, stepper.controls(l, block, rect))
    local middle = { x = minus.x + minus.w, y = rect.y, w = plus.x - minus.x - minus.w, h = minus.h }
    util.put(canvas, block.value, { x = middle.x, w = middle.w, align = "center", size = l.text.l, bold = true,
        baseline = util.baseline(middle.y, middle.h, l.text.l) })
    if not block.sub then return end
    local top = rect.y + minus.h + l.px(STEP_SUB_GAP)
    util.put(canvas, block.sub, { x = rect.x, w = rect.w, align = "center", size = l.text.s, ink = "dark",
        baseline = util.baseline(top, util.line_height(l.text.s), l.text.s) })
end

input.button = button
input.button_row = button_row
input.stepper = stepper

return input
