local layout = require("poker/ui/layout")

local controls = {}

local PRIMARY_WEIGHT = 1.4
local SECONDARY_WEIGHT = 1
local ACTION_WEIGHTS = { SECONDARY_WEIGHT, PRIMARY_WEIGHT, SECONDARY_WEIGHT }
local SIZING_WEIGHTS = { 1.3, 0.8, 2.7, 0.8 }
local SIZING_CELL = { back = 1, minus = 2, confirm = 3, plus = 4 }
local CONFIRM_CELL = { back = 1, accept = 2 }
local HELP_LABEL = "?"
local CONFIRM_WEIGHTS = { SECONDARY_WEIGHT, PRIMARY_WEIGHT }

local function style_of(primary)
    return primary and "filled" or "outline"
end

local function action_controls(l, model)
    local cells = layout.row(l.bar, ACTION_WEIGHTS, l.gap)
    local out = {}
    for index, button in ipairs(model.actions) do
        out[index] = { id = button.id, rect = cells[index], label = button.label, detail = button.detail,
            style = style_of(button.primary), disabled = button.disabled, button = button,
            action_icon = not button.disabled and button.id or nil }
    end
    return out
end

local function quick_controls(l, sizing, chosen)
    local cells = layout.row(l.sizing_quick, layout.even(#sizing.options), l.gap)
    local out = {}
    for index, option in ipairs(sizing.options) do
        out[index] = { id = "size", rect = cells[index], label = option.label, detail = option.detail,
            style = style_of(option.total == chosen.total), total = option.total, compact = true }
    end
    return out
end

local function sizing_controls(l, model, state)
    local sizing = model.sizing
    local chosen = sizing.describe(state.total)
    local out = quick_controls(l, sizing, chosen)
    local cells = layout.row(l.sizing_controls, SIZING_WEIGHTS, l.gap)
    out[#out + 1] = { id = "back", rect = cells[SIZING_CELL.back], label = model.labels.back, style = "outline" }
    out[#out + 1] = { id = "step_down", rect = cells[SIZING_CELL.minus], glyph = "minus", style = "outline" }
    out[#out + 1] = { id = "sizing_confirm", rect = cells[SIZING_CELL.confirm], label = chosen.label,
        detail = chosen.detail, style = "filled" }
    out[#out + 1] = { id = "step_up", rect = cells[SIZING_CELL.plus], glyph = "plus", style = "outline" }
    return out
end

local function confirm_controls(l, model, state)
    local cells = layout.row(l.bar, CONFIRM_WEIGHTS, l.gap)
    return {
        { id = "back", rect = cells[CONFIRM_CELL.back], label = model.labels.back, style = "outline" },
        { id = "accept", rect = cells[CONFIRM_CELL.accept], label = state.confirm.accept, style = "filled" },
    }
end

function controls.build(l, model, state)
    local out
    if state.mode == "sizing" and model.sizing then
        out = sizing_controls(l, model, state)
    elseif state.mode == "confirm" then
        out = confirm_controls(l, model, state)
    else
        out = action_controls(l, model)
    end
    out[#out + 1] = { id = "help", rect = l.help, label = HELP_LABEL, style = "text" }
    out[#out + 1] = { id = "menu", rect = l.menu, label = model.labels.menu, style = "text" }
    return out
end

function controls.at(list, x, y)
    for _, control in ipairs(list) do
        if not control.disabled and layout.contains(control.rect, x, y) then return control end
    end
    return nil
end

return controls
