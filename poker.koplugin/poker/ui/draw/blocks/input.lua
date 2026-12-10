local buttons = require("poker/ui/draw/buttons")
local layout = require("poker/ui/layout")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/ui/draw/blocks/util")

local input = {}

local STEP_WIDTH = 96
local STEP_SUB_GAP = 6
local STEP_PAD = 12

function input.row_controls(l, specs, rect)
    local weights = layout.even(#specs)
    for index, spec in ipairs(specs) do weights[index] = spec.weight or weights[index] end
    local cells = layout.row(rect, weights, l.gap)
    local out = {}
    for index, spec in ipairs(specs) do
        out[index] = { id = spec.id, go = spec.go, rect = cells[index], label = spec.label, detail = spec.detail,
            icon = spec.icon, style = spec.style or "outline", compact = spec.size ~= "l", disabled = spec.disabled }
    end
    return out
end

function input.paint_controls(canvas, l, list)
    for _, control in ipairs(list) do buttons.draw(canvas, l, control) end
end

local function row_handler(specs_of)
    local handler = {}
    function handler.measure(_, l)
        return util.min_height(l, metrics.BUTTON_HEIGHT)
    end
    function handler.controls(l, block, rect)
        return input.row_controls(l, specs_of(block), rect)
    end
    function handler.paint(canvas, l, block, rect)
        input.paint_controls(canvas, l, handler.controls(l, block, rect))
    end
    return handler
end

local stepper = {}

local function step_height(l)
    return util.min_height(l, metrics.BUTTON_HEIGHT)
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

input.button = row_handler(function(block) return { block } end)
input.button_row = row_handler(function(block) return block.buttons end)
input.stepper = stepper

return input
