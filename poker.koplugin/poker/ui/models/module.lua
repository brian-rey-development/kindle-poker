local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local words = require("poker/ui/models/academy_words")

-- The lessons of a module in order, then its exam. data is { module, lessons = { { title, read, open } },
-- exam = { open, size, best, passed }, result = { score, total, passed } }.
local module = { refresh_on_return = true }

local GAP = build.GAP

function module.initial()
    return {}
end

local function lesson_state(t, lesson)
    if lesson.read then return t("ui.academy.read") end
    return lesson.open and t("ui.academy.open") or nil
end

local function lesson_row(t, data, number, lesson)
    return {
        kind = "chevron_row", title = number .. ". " .. words.say(t, lesson.title), value = lesson_state(t, lesson),
        dim = not lesson.open,
        go = lesson.open and common.go("lesson", { module = data.module, number = number }) or nil,
    }
end

local function result_blocks(t, result)
    if not result then return {} end
    local key = result.passed and "ui.academy.exam_passed" or "ui.academy.exam_failed"
    return { build.text(t(key, { score = result.score, total = result.total }), GAP.STEP, { bold = true }) }
end

local function exam_about(t, exam)
    if not exam.open then return t("ui.academy.exam_locked") end
    if exam.best then return t("ui.academy.exam_best", { score = exam.best.score, total = exam.best.total }) end
    return t("ui.academy.exam_about", { total = exam.size })
end

local function exam_row(t, data)
    local exam = data.exam
    return {
        kind = "chevron_row", title = t("ui.academy.exam"), subtitle = exam_about(t, exam),
        value = exam.passed and t("ui.academy.passed") or nil, dim = not exam.open,
        id = exam.open and "exam" or nil,
    }
end

function module.press(state, data, id)
    if id ~= "exam" or not data.exam.open then return state end
    return state, { effect = "start_exam", module = data.module }
end

function module.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.academy.module." .. data.module),
            sub = t("ui.academy.module_about." .. data.module) },
    }
    common.append(blocks, result_blocks(t, data.result))
    for number, lesson in ipairs(data.lessons) do blocks[#blocks + 1] = lesson_row(t, data, number, lesson) end
    blocks[#blocks + 1] = exam_row(t, data)
    return { id = "module", back = true, blocks = blocks }
end

return module
