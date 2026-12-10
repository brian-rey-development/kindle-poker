local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local grade = require("poker/academy/grade")
local marks = require("poker/ui/models/puzzle_marks")
local puzzle_state = require("poker/ui/models/puzzle_state")
local scene_view = require("poker/ui/models/scene_view")
local util = require("poker/core/util")
local words = require("poker/ui/models/academy_words")

-- One exercise on screen. data is the one puzzle_state reads, plus family, level and lesson. exam is
-- { n, total } in an exam. A lesson shows the same puzzle under its own heading and stepper, and moves on
-- by itself.
local puzzle = { initial = puzzle_state.initial, press = puzzle_state.press, done = puzzle_state.done }

local GAP = build.GAP

local ASK_LINES = 4
local TEXT_LINES = 8
local PAIR_GLYPHS = 19
local MAIN_WEIGHT = 1.4
local VERDICTS = { wrong = "ui.academy.wrong", right = "ui.academy.right", solved = "ui.academy.solution" }
local TAPS = { cards = "cards", seat = "seat" }

local function heading(t, data)
    if data.heading then return data.heading end
    if data.exam then return t("ui.academy.exam_question", data.exam) end
    local name = words.family(t, data.family)
    if not data.level then return name end
    return format.join(name, t("ui.academy.level", { n = data.level }))
end

local function meta_line(t, state, data)
    local steps = #data.exercise.steps
    return build.small(format.join(heading(t, data),
        steps > 1 and t("ui.academy.step", { n = state.step, total = steps }) or nil))
end

local function scene_block(t, state, data)
    local step = puzzle_state.step(state, data)
    return scene_view.block(t, data.exercise.scene, {
        tap = state.phase == "question" and TAPS[step.kind] or nil,
        mark_card = marks.cards(state, step), mark_seat = marks.seats(state, step),
    }, GAP.PAIR)
end

local function glyphs(text)
    return #text:gsub("[\128-\191]", "")
end

local function option_button(t, option)
    return { label = words.say(t, option.label), id = "opt:" .. option.id }
end

local function all_short(buttons)
    for _, button in ipairs(buttons) do
        if glyphs(button.label) > PAIR_GLYPHS then return false end
    end
    return true
end

local function paired(buttons)
    local out = {}
    for index = 1, #buttons, 2 do
        out[#out + 1] = { kind = "button_row", buttons = { buttons[index], buttons[index + 1] }, bottom = true,
            before = GAP.PAIR }
    end
    return out
end

-- Short options go two to a row, which leaves the room above to the table and the cards.
local function option_blocks(t, step)
    local buttons = {}
    for index, option in ipairs(step.options) do buttons[index] = option_button(t, option) end
    if all_short(buttons) then return paired(buttons) end
    local out = {}
    for index, button in ipairs(buttons) do
        out[index] = util.merge(button, { kind = "button", bottom = true, before = GAP.STEP })
    end
    return out
end

local ANSWERS = {
    choice = function(t, _, step) return option_blocks(t, step) end,
    cards = function(t, state, step)
        local count = puzzle_state.picked_count(state)
        return { {
            kind = "button", id = "submit", style = "filled", label = t("ui.academy.check"),
            detail = t("ui.academy.picked", { n = count, total = step.pick }), disabled = count ~= step.pick,
            bottom = true, before = GAP.LEAD,
        } }
    end,
    seat = function(t) return { build.text(t("ui.academy.touch_seat"), GAP.LEAD, { bottom = true }) } end,
}

local function top_blocks(t, state, data)
    return { meta_line(t, state, data), data.stepper }
end

local function question_blocks(t, state, data)
    local step = puzzle_state.step(state, data)
    local blocks = common.append(top_blocks(t, state, data), {
        build.text(words.say(t, step.ask), GAP.CLOSE, { bold = true, max_lines = ASK_LINES }),
        scene_block(t, state, data),
    })
    return common.append(blocks, ANSWERS[step.kind](t, state, step))
end

local function verdict_text(t, state)
    local change = state.change
    local rating = change and change ~= 0 and t("ui.academy.rating_change",
        { change = (change > 0 and "+" or "") .. change }) or nil
    return format.join(t(VERDICTS[state.phase]), rating)
end

local function reason_text(t, state, step)
    if state.phase ~= "wrong" then return words.say(t, step.explain) end
    return words.say(t, state.result.why) or t("ui.academy.try_again")
end

local function answer_line(t, state, step)
    if state.phase ~= "solved" or step.kind ~= "choice" then return nil end
    local right = grade.option(step, step.answer)
    return build.text(t("ui.academy.answer_was", { answer = words.say(t, right.label) }), GAP.CLOSE, { bold = true })
end

local function feedback_blocks(t, state, data)
    local step = puzzle_state.step(state, data)
    local blocks = common.append(top_blocks(t, state, data), {
        scene_block(t, state, data), build.text(verdict_text(t, state), GAP.LEAD, { size = "l", bold = true }),
    })
    blocks[#blocks + 1] = answer_line(t, state, step)
    blocks[#blocks + 1] = build.text(reason_text(t, state, step), GAP.STEP, { ink = "dark", max_lines = TEXT_LINES })
    return blocks
end

function puzzle.main_button(label, id)
    return { label = label, id = id, style = "filled", weight = MAIN_WEIGHT }
end

local main_button = puzzle.main_button

local function done_footer(t, data)
    if data.lesson then return { main_button(t("ui.academy.continue"), "advance") } end
    -- An exam only moves forward.
    if data.exam then return { main_button(t("ui.academy.next"), "next") } end
    return {
        { label = t("ui.academy.leave"), style = "outline", weight = 1, go = { back = true } },
        main_button(t("ui.academy.next"), "next"),
    }
end

local function footer_of(t, state, data)
    if state.phase == "wrong" then
        return {
            { label = t("ui.academy.show_solution"), id = "solve", style = "outline", weight = 1 },
            main_button(t("ui.academy.retry"), "retry"),
        }
    end
    if not puzzle_state.is_last(state, data) then return { main_button(t("ui.academy.continue"), "continue") } end
    return done_footer(t, data)
end

function puzzle.page(state, data, t)
    local page = { id = "puzzle", back = true, stage = state.step .. " " .. state.phase }
    if state.phase == "question" then
        page.blocks = question_blocks(t, state, data)
        return page
    end
    page.blocks, page.footer = feedback_blocks(t, state, data), footer_of(t, state, data)
    return page
end

return puzzle
