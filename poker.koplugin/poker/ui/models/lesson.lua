local build = require("poker/ui/models/blocks")
local format = require("poker/ui/format")
local puzzle = require("poker/ui/models/puzzle")
local scene_view = require("poker/ui/models/scene_view")
local util = require("poker/core/util")
local words = require("poker/ui/models/academy_words")

-- A lesson read one page at a time. A page is text, with or without a picture of a situation, or a question
-- to answer before going on. data is { id, title, pages = { { text, scene } or { puzzle = puzzle data } } }.
local lesson = {}

local GAP = build.GAP
local BODY_LINES = 12

local function fresh(page)
    return { page = page, puzzle = puzzle.initial() }
end

function lesson.initial()
    return fresh(1)
end

local function advanced(state, data)
    if state.page < #data.pages then return fresh(state.page + 1) end
    return state, { effect = "lesson_done", id = data.id }
end

function lesson.press(state, data, id)
    local page = data.pages[state.page]
    local answered = not page.puzzle or puzzle.done(state.puzzle, page.puzzle)
    if id == "advance" and answered then return advanced(state, data) end
    if id == "previous" and state.page > 1 then return fresh(state.page - 1) end
    if not page.puzzle then return state end
    return util.merge(state, { puzzle = puzzle.press(state.puzzle, page.puzzle, id) })
end

local function footer_of(t, state, data)
    local last = state.page == #data.pages
    local forward = puzzle.main_button(t(last and "ui.academy.finish" or "ui.academy.continue"), "advance")
    if state.page == 1 then return { forward } end
    return { { label = t("ui.academy.previous"), id = "previous", style = "outline", weight = 1 }, forward }
end

local function counter(t, state, data)
    return format.join(words.say(t, data.title),
        t("ui.academy.of", { n = state.page, total = #data.pages }))
end

local function stepper(state, data)
    return { kind = "segments", ratio = state.page / #data.pages, count = #data.pages, before = GAP.STEP }
end

local function reading_page(t, state, data, page)
    local blocks = { build.small(counter(t, state, data)), stepper(state, data) }
    if page.scene then blocks[#blocks + 1] = scene_view.block(t, page.scene, nil, GAP.LEAD) end
    blocks[#blocks + 1] = build.text(words.say(t, page.text), GAP.LEAD, { max_lines = BODY_LINES })
    return { id = "lesson", back = true, stage = tostring(state.page), blocks = blocks,
        footer = footer_of(t, state, data) }
end

function lesson.page(state, data, t)
    local page = data.pages[state.page]
    if not page.puzzle then return reading_page(t, state, data, page) end
    local asked = util.merge(page.puzzle, { heading = counter(t, state, data), stepper = stepper(state, data) })
    local shown = puzzle.page(state.puzzle, asked, t)
    return util.merge(shown, { id = "lesson", stage = state.page .. " " .. shown.stage })
end

return lesson
