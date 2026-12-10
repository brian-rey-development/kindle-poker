local academy_scenes = require("support/academy_scenes")
local academy_walk = require("support/academy_walk")
local dataset = require("poker/academy/dataset")
local navigator = require("poker/ui/navigator")
local play_env = require("support/play_env")
local progress = require("poker/academy/progress")
local puzzles = require("poker/ui/gateway/academy_puzzles")
local registry = require("poker/ui/models/registry")
local sample = require("support/academy_sample")
local translator = require("support/demo/translator")
local util = require("poker/core/util")

local t = translator.new("es")
local MAX_PRESSES = 100

local function open(backend, options)
    local game = play_env.new_game(backend)
    local api, today = academy_scenes.gateway(game, t, options)
    local nav = assert(navigator.new({ screens = registry.screens(), gateway = api, t = t, start = "academy" }))
    return nav, game, today, api
end

local function press(nav, ...)
    for _, id in ipairs({ ... }) do nav:press({ id = id }) end
end

local function puzzle_state(nav)
    local frame = nav:frame()
    if frame.name == "lesson" then return frame.state.puzzle, frame.data.pages[frame.state.page].puzzle end
    return frame.state, frame.data
end

local function solve(nav)
    local state, data = puzzle_state(nav)
    press(nav, unpack(academy_walk.right_answer(data.exercise.steps[state.step])))
end

local function read_module(nav)
    nav:apply({ to = "module", args = { module = "01" } })
    nav:apply({ to = "lesson", args = { module = "01", number = 1 } })
    press(nav, "advance", "advance")
    solve(nav)
    press(nav, "advance")
    nav:apply({ to = "lesson", args = { module = "01", number = 2 } })
    press(nav, "advance")
end

local function miss(nav)
    local data = nav:frame().data
    press(nav, unpack(academy_walk.wrong_answers(data.exercise.scene, data.exercise.steps[1])[1]))
end

local function finish_question(nav)
    while nav:frame().state.step < #nav:frame().data.exercise.steps do
        press(nav, "continue")
        solve(nav)
    end
    press(nav, "next")
end

-- Misses the first misses questions and solves the rest.
local function take_exam(nav, misses)
    for _ = 1, MAX_PRESSES do
        if nav:frame().name ~= "puzzle" then return end
        if nav:frame().args.at <= misses then
            miss(nav)
        else
            solve(nav)
        end
        finish_question(nav)
    end
end

local function control_ids(nav)
    local out = {}
    for _, button in ipairs(nav:page().footer or {}) do out[#out + 1] = button.id or "leave" end
    return out
end

describe("reading a module", function()
    it("marks each lesson as read, opens the next one and then the exam", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ to = "module", args = { module = "01" } })
        assert.is_false(nav:frame().data.lessons[2].open)
        assert.is_false(nav:frame().data.exam.open)
        nav:pop()
        read_module(nav)
        local data = nav:frame().data
        assert.are.equal("module", nav:frame().name)
        assert.is_true(data.lessons[1].read and data.lessons[2].read)
        assert.is_true(data.exam.open)
    end)

    it("ends the exam on the module with the score, and remembers it", function()
        local nav, game = open(play_env.backend(20000))
        read_module(nav)
        press(nav, "exam")
        local total = #nav:frame().args.picks
        take_exam(nav, 0)
        assert.are.equal("module", nav:frame().name)
        assert.are.same({ score = total, total = total, passed = true }, nav:frame().data.result)
        assert.are.equal(total, game:academy_progress().exams["01"].score)
        assert.are.equal(2, #nav.stack)
    end)

    it("fails an exam with too many misses and keeps the next module closed", function()
        local nav = open(play_env.backend(20000))
        read_module(nav)
        press(nav, "exam")
        local total = #nav:frame().args.picks
        take_exam(nav, 3)
        assert.are.same({ score = total - 3, total = total, passed = false }, nav:frame().data.result)
        nav:pop()
        assert.is_false(nav:frame().data.modules[2].open)
        assert.are.same({ kind = "exam", module = "01" }, nav:frame().data.next)
    end)

    it("opens the next module once the exam is passed", function()
        local nav = open(play_env.backend(20000))
        assert.is_false(nav:frame().data.modules[2].open)
        read_module(nav)
        press(nav, "exam")
        take_exam(nav, 0)
        nav:pop()
        assert.is_true(nav:frame().data.modules[2].open)
        assert.are.equal("02", nav:frame().data.next.module)
    end)

    it("asks only about the families of the module", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ effect = "start_exam", module = "02" })
        for _, place in ipairs(nav:frame().args.picks) do assert.are.equal("rules", place.family) end
    end)

    it("gives no second try on an exam question, and no way out of the last one", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ effect = "start_exam", module = "02" })
        miss(nav)
        assert.are.equal("solved", nav:frame().state.phase)
        press(nav, "retry")
        assert.are.equal("solved", nav:frame().state.phase)
        assert.are.same({ "next" }, control_ids(nav))
    end)

    it("shows one step per page at the top, on text pages and on questions", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ to = "lesson", args = { module = "01", number = 1 } })
        local total = #nav:frame().data.pages
        for number = 1, total do
            local bar = nav:page().blocks[2]
            assert.are.equal("segments", bar.kind)
            assert.are.equal(total, bar.count)
            assert.are.equal(number / total, bar.ratio)
            if nav:frame().data.pages[number].puzzle then break end
            press(nav, "advance")
        end
        assert.is_not_nil(nav:frame().data.pages[nav:frame().state.page].puzzle)
    end)

    it("does not skip a question of a lesson that was not answered", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ to = "lesson", args = { module = "01", number = 1 } })
        press(nav, "advance", "advance", "advance")
        assert.are.equal("lesson", nav:frame().name)
        assert.are.equal(3, nav:frame().state.page)
    end)

    it("does not move the place reached in practice", function()
        local nav, game = open(play_env.backend(20000))
        read_module(nav)
        press(nav, "exam")
        take_exam(nav, 0)
        assert.are.same({}, game:academy_progress().cursor)
    end)
end)

describe("practising a skill", function()
    local function open_rules()
        local backend = play_env.backend(20000)
        local nav, game, today = open(backend)
        nav:apply({ to = "puzzle", args = { mode = "skill", family = "rules" } })
        return nav, game, today, backend
    end

    it("counts the exercise once, at the first answer", function()
        local nav, game = open_rules()
        press(nav, "opt:b", "retry", "opt:c", "retry", "opt:a")
        local skill = progress.skill(game:academy_progress(), "rules")
        assert.are.equal(1, skill.done)
        assert.are.equal(0, skill.correct)
    end)

    it("shows the rating change on the answer that counted and never again", function()
        local nav = open_rules()
        press(nav, "opt:b")
        assert.is_true(nav:frame().state.change < 0)
        press(nav, "retry", "opt:a")
        assert.are.equal("right", nav:frame().state.phase)
        assert.is_false(nav:frame().state.change)
    end)

    it("does not repeat the rating change on the solution", function()
        local nav = open_rules()
        press(nav, "opt:b", "solve")
        assert.is_false(nav:frame().state.change)
    end)

    it("ignores a solution or a continue tapped out of turn", function()
        local nav = open_rules()
        press(nav, "solve", "continue", "retry")
        assert.are.equal("question", nav:frame().state.phase)
        press(nav, "opt:a", "solve")
        assert.are.equal("right", nav:frame().state.phase)
    end)

    it("keeps the same exercise when the screen reloads after sleeping", function()
        local nav = open(play_env.backend(20000))
        nav:apply({ to = "puzzle", args = { mode = "skill", family = "pot_odds" } })
        local shown = nav:frame().data.exercise
        nav:reload()
        assert.are.equal(shown, nav:frame().data.exercise)
    end)

    it("keeps the progress after the plugin is closed", function()
        local nav, _, _, backend = open_rules()
        press(nav, "opt:a")
        local saved = play_env.new_game(backend):academy_progress()
        assert.are.equal(1, progress.skill(saved, "rules").correct)
    end)

    it("brings a missed exercise back the next day as a review", function()
        local nav, game, today = open_rules()
        press(nav, "opt:b")
        nav:pop()
        assert.are.equal(0, nav:frame().data.due)
        today.day = today.day + 1
        nav:reload()
        assert.are.same({ kind = "review", count = 1 }, nav:frame().data.next)
        nav:apply({ to = "puzzle", args = { mode = "review" } })
        assert.are.equal("rules.1.001", nav:frame().data.exercise.id)
        press(nav, "opt:a", "next")
        assert.are.equal("academy", nav:frame().name)
        assert.are.equal(0, #progress.due(game:academy_progress(), today.day))
    end)

    it("drops from the review an exercise the data no longer has", function()
        local nav, game, today, api = open(play_env.backend(20000))
        assert(game:save_academy(progress.answer(game:academy_progress(),
            { family = "rules", level = 1, correct = false, today = today.day - 1, id = "rules.1.999" })))
        local data, err = api.load("puzzle", { mode = "review" })
        assert.is_nil(data)
        assert.are.equal("nothing_due", err.code)
        assert.are.equal(0, progress.waiting(game:academy_progress()))
        assert.are.equal("academy", nav:frame().name)
    end)

    it("rates a skill made on the device", function()
        local nav, game = open(play_env.backend(20000))
        nav:apply({ to = "puzzle", args = { mode = "skill", family = "pot_odds" } })
        solve(nav)
        assert.are.equal(1, progress.skill(game:academy_progress(), "pot_odds").correct)
        press(nav, "next")
        assert.are.equal("question", nav:frame().state.phase)
    end)
end)

describe("the academy without data", function()
    it("still offers the skills made on the device", function()
        local empty = dataset.new(function() return nil end)
        local nav = open(play_env.backend(20000), { data = empty })
        local data = nav:frame().data
        assert.are.same({}, data.modules)
        assert.are.equal(3, data.skills)
        assert.are.equal("skill", data.next.kind)
    end)
end)

local function question_of(nav)
    for _, page in ipairs(nav:frame().data.pages) do
        if page.puzzle then return page.puzzle end
    end
    return nil
end

describe("what a player could lose or break", function()
    it("keeps the exam score when the player goes back after the last answer", function()
        local nav, game = open(play_env.backend(20000))
        nav:apply({ effect = "start_exam", module = "02" })
        miss(nav)
        nav:pop()
        assert.are.same({ score = 0, total = 1 }, game:academy_progress().exams["02"])
    end)

    it("refreshes the screen when the review due is no longer in the data", function()
        local nav, game = open(play_env.backend(20000))
        assert(game:save_academy(progress.answer(game:academy_progress(),
            { family = "rules", level = 1, id = "rules.1.999", correct = false, today = 19000 })))
        nav:reload()
        assert.are.equal(1, nav:frame().data.due)
        nav:apply({ to = "puzzle", args = { mode = "review" } })
        assert.are.equal("academy", nav:frame().name)
        assert.are.equal(0, nav:frame().data.due)
    end)

    it("rates a question of a lesson once, and not when it is read again", function()
        local nav, game = open(play_env.backend(20000))
        nav:apply({ to = "lesson", args = { module = "01", number = 1 } })
        local question = question_of(nav)
        assert.is_number(question.record(true))
        assert.is_nil(question.record(true))
        assert(game:save_academy(progress.read_lesson(game:academy_progress(), nav:frame().data.id)))
        nav:reload()
        assert.is_nil(question_of(nav).record(true))
    end)

    it("practises the closest level that has exercises", function()
        local data = dataset.new(function(name)
            if name == "index" then return { families = { { id = "rules", levels = { 0, 0, 1 } } } } end
            return name == "rules_3" and sample.load("rules_1") or nil
        end)
        local load = puzzles.loader({
            academy = data, today = function() return 1 end,
            game = { academy_progress = progress.empty },
        })
        assert.are.equal(3, load({ mode = "skill", family = "rules" }).level)
    end)
end)

local function with_optional_first()
    return dataset.new(function(name)
        if name ~= "index" then return sample.load(name) end
        local index = util.deep_copy(sample.load("index"))
        index.modules[1].optional = true
        return index
    end)
end

describe("an optional module", function()
    it("leaves the next one open from the start", function()
        local nav = open(play_env.backend(20000), { data = with_optional_first() })
        assert.is_true(nav:frame().data.modules[2].open)
        assert.are.equal("01", nav:frame().data.next.module)
    end)

    it("is no longer recommended once a later one was started", function()
        local nav, game = open(play_env.backend(20000), { data = with_optional_first() })
        assert(game:save_academy(progress.read_lesson(game:academy_progress(), "lesson.02.01")))
        nav:reload()
        assert.are.equal("02", nav:frame().data.next.module)
    end)
end)

describe("the skills to practise", function()
    it("leave out the hand that is only followed inside its lesson", function()
        local data = dataset.new(function(name)
            if name ~= "index" then return sample.load(name) end
            return { families = { { id = "first_hand", levels = { 3 } }, { id = "rules", levels = { 1 } } } }
        end)
        local listed = puzzles.families({ academy = data })
        assert.are.equal("rules", listed[1])
        assert.is_nil(util.set_of(listed).first_hand)
    end)
end)

describe("every academy screen", function()
    it("builds from the sample data", function()
        for _, scene in ipairs(academy_scenes.scenes()) do
            assert.is_table(scene.page(t).blocks, scene.name)
        end
    end)

end)
