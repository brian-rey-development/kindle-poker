local grade = require("poker/academy/grade")
local lesson_model = require("poker/ui/models/lesson")
local page = require("poker/ui/draw/page")
local page_layout = require("poker/ui/page_layout")
local puzzle = require("poker/ui/models/puzzle")
local scene = require("poker/academy/scene")
local svg_canvas = require("support/svg_canvas")

-- Plays every step of an exercise through the puzzle screen, each wrong answer and the right one, and
-- reports every screen that does not fit and every answer the player could not touch.
local academy_walk = {}

local function words_of(text)
    local out = {}
    for word in text:gmatch("%S+") do out[#out + 1] = word end
    return out
end

local function wrong_cards(shown, step)
    local all = {}
    for _, code in ipairs(scene.codes(shown.board or "")) do all[#all + 1] = code end
    for _, code in ipairs(scene.codes(shown.hero or "")) do all[#all + 1] = code end
    for _, hand in ipairs(shown.hands or {}) do
        for _, code in ipairs(scene.codes(hand.cards)) do all[#all + 1] = code end
    end
    for first = 1, #all - step.pick + 1 do
        local picked = {}
        for index = first, first + step.pick - 1 do picked[all[index]] = true end
        if not grade.check(step, picked).correct then
            local presses = {}
            for index = first, first + step.pick - 1 do presses[#presses + 1] = "card:" .. all[index] end
            presses[#presses + 1] = "submit"
            return presses
        end
    end
end

function academy_walk.right_answer(step)
    if step.kind == "choice" then return { "opt:" .. step.answer } end
    if step.kind == "seat" then return { "seat:" .. step.accept[1] } end
    local presses = {}
    for _, code in ipairs(words_of(step.accept[1])) do presses[#presses + 1] = "card:" .. code end
    presses[#presses + 1] = "submit"
    return presses
end

function academy_walk.wrong_answers(shown, step)
    local out = {}
    if step.kind == "choice" then
        for _, option in ipairs(step.options) do
            if option.id ~= step.answer then out[#out + 1] = { "opt:" .. option.id } end
        end
    elseif step.kind == "seat" then
        local accepted = {}
        for _, position in ipairs(step.accept) do accepted[position] = true end
        for _, position in ipairs(scene.POSITIONS) do
            if not accepted[position] then return { { "seat:" .. position } } end
        end
    else
        out[#out + 1] = wrong_cards(shown, step)
    end
    return out
end

-- What the player must be able to touch to give any accepted answer.
local function targets(step)
    local out = {}
    if step.kind == "choice" then
        for _, option in ipairs(step.options) do out[#out + 1] = "opt:" .. option.id end
    elseif step.kind == "seat" then
        for _, position in ipairs(step.accept) do out[#out + 1] = "seat:" .. position end
    else
        for _, accepted in ipairs(step.accept) do
            for _, code in ipairs(words_of(accepted)) do out[#out + 1] = "card:" .. code end
        end
    end
    return out
end

-- A key that was never translated has no space after the dot, unlike a line that starts at the end of a
-- sentence.
local function looks_like_key(text)
    for _, prefix in ipairs({ "ex", "lesson", "ui" }) do
        if text:find("^" .. prefix .. "%.[%w_]") then return true end
    end
    return false
end

local function check_screen(context, model, label)
    local canvas = svg_canvas.new(context.screen.width, context.screen.height)
    local arranged = page_layout.arrange(canvas, context.layout, model, 1, context.labels)
    page.paint(canvas, context.layout, arranged)
    if arranged.pages > 1 then context.report(label .. " needs " .. arranged.pages .. " pages") end
    for _, text in ipairs(canvas.texts) do
        if text.overflow or text.text:find("%.%.%.$") then context.report(label .. " cuts " .. text.text) end
        if text.text:find("{%w+}") or looks_like_key(text.text) then
            context.report(label .. " shows raw " .. text.text)
        end
    end
    return arranged
end

local function arrange(context, state, data, label)
    return check_screen(context, puzzle.page(state, data, context.t), label)
end

local function check_targets(context, arranged, step, label)
    local found = {}
    for _, control in ipairs(arranged.controls) do
        found[control.id or ""] = control
    end
    for _, id in ipairs(targets(step)) do
        local control = found[id]
        if not control then
            context.report(label .. " has nothing to touch for " .. id)
        elseif math.min(control.rect.w, control.rect.h) < context.layout.touch_min then
            context.report(label .. " target too small " .. id)
        end
    end
end

local function pressed(state, data, presses)
    for _, id in ipairs(presses) do state = puzzle.press(state, data, id) end
    return state
end

-- The reading pages of a lesson. Its questions are exercises, which have their own walk.
function academy_walk.lesson(context, lesson)
    local data = { id = lesson.id, title = lesson.title, pages = lesson.pages }
    for number, shown in ipairs(lesson.pages) do
        if not shown.exercise then
            local model = lesson_model.page({ page = number }, data, context.t)
            check_screen(context, model, lesson.id .. " page " .. number)
        end
    end
end

-- context is { t, screen, layout, labels, report }.
function academy_walk.exercise(context, exercise, heading)
    local data = { exercise = exercise, heading = heading, record = function() return -16 end }
    local state = puzzle.initial()
    for number, step in ipairs(exercise.steps) do
        local label = exercise.id .. " step " .. number
        check_targets(context, arrange(context, state, data, label), step, label)
        for _, presses in ipairs(academy_walk.wrong_answers(exercise.scene, step)) do
            local wrong = pressed(state, data, presses)
            arrange(context, wrong, data, label .. " wrong " .. presses[1])
            arrange(context, puzzle.press(wrong, data, "solve"), data, label .. " solved " .. presses[1])
        end
        local right = pressed(state, data, academy_walk.right_answer(step))
        if right.phase ~= "right" then context.report(label .. " does not accept its own answer") end
        arrange(context, right, data, label .. " right")
        state = puzzle.press(right, data, "continue")
    end
end

return academy_walk
