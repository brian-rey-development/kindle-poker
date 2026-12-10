local actions = require("poker/ui/presenter/actions")

local interaction = {}

local HOLD_STEP_MULTIPLIER = 10

function interaction.new()
    return { mode = "actions" }
end

local function confirming(state, action, confirm, return_mode)
    return { mode = "confirm", pending = action, confirm = confirm, return_mode = return_mode, total = state.total }
end

local function press_button(state, model, control)
    local button = control.button
    if button.opens_sizing then return { mode = "sizing", total = model.sizing.default } end
    if button.confirm then return confirming(state, button.action, button.confirm, "actions") end
    if button.id == actions.NEXT_HAND then return interaction.new(), { next_hand = true } end
    return interaction.new(), { submit = button.action }
end

local function step(state, model, direction, hold)
    local delta = model.sizing.step * direction * (hold and HOLD_STEP_MULTIPLIER or 1)
    local total = model.sizing.describe(state.total + delta).total
    return { mode = "sizing", total = total }
end

local function confirm_sizing(state, model)
    local chosen = model.sizing.describe(state.total)
    if chosen.confirm then return confirming(state, chosen.action, chosen.confirm, "sizing") end
    return interaction.new(), { submit = chosen.action }
end

local function go_back(state)
    if state.mode == "confirm" and state.return_mode == "sizing" then
        return { mode = "sizing", total = state.total }
    end
    return interaction.new()
end

function interaction.press(state, model, control, hold)
    local id = control.id
    if id == "menu" then return state, { menu = true } end
    if id == "back" then return go_back(state) end
    if id == "accept" then return interaction.new(), { submit = state.pending } end
    if id == "size" then return { mode = "sizing", total = control.total } end
    if id == "step_down" then return step(state, model, -1, hold) end
    if id == "step_up" then return step(state, model, 1, hold) end
    if id == "sizing_confirm" then return confirm_sizing(state, model) end
    return press_button(state, model, control)
end

return interaction
