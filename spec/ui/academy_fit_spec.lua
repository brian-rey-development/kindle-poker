local academy_walk = require("support/academy_walk")
local dataset = require("poker/academy/dataset")
local format = require("poker/ui/format")
local i18n = require("poker/i18n/init")
local navigator = require("poker/ui/navigator")
local page_layout = require("poker/ui/page_layout")
local render = require("support/render")
local sample = require("support/academy_sample")
local schema = require("poker/academy/schema")
local translator = require("support/demo/translator")
local ui_env = require("support/ui_env")

local LANGUAGES = { "es", "en" }
local MAX_LEVEL = 5
local SHOWN = 20

local function each_exercise(data, visit)
    for _, family in ipairs(data:families()) do
        for level = 1, MAX_LEVEL do
            for _, exercise in ipairs(data:level(family.id, level)) do visit(exercise, family.id, level) end
        end
    end
end

local function each_lesson(data, visit)
    for _, module in ipairs(data:modules()) do
        for number, listed in ipairs(module.lessons) do visit(data:lesson(module.id, number), listed) end
    end
end

local function walk(data, context)
    each_exercise(data, function(exercise) academy_walk.exercise(context, exercise, "x") end)
    each_lesson(data, function(lesson) academy_walk.lesson(context, lesson) end)
end

local function failures(data, translate_for)
    local out = {}
    for _, lang in ipairs(LANGUAGES) do
        format.set_language(lang)
        local t = translate_for(lang)
        for _, screen in ipairs(render.SCREENS) do
            walk(data, {
                t = t, screen = screen, layout = page_layout.compute(screen), labels = navigator.labels(t),
                report = function(what) out[#out + 1] = lang .. " " .. screen.name .. " " .. what end,
            })
        end
    end
    return { unpack(out, 1, SHOWN) }
end

local function lesson_problems(data, lesson, listed)
    if not lesson then return { "the file is missing" } end
    local out = schema.lesson(lesson)
    if lesson.id ~= listed.id then out[#out + 1] = "the index lists another id" end
    for _, page in ipairs(lesson.pages) do
        if page.exercise and not data:find(page.exercise) then out[#out + 1] = "no exercise " .. page.exercise end
    end
    return out
end

-- A player has to see the whole question, the whole scene and every answer without turning a page.
describe("the academy on one screen", function()
    teardown(ui_env.reset)

    it("fits the longest texts the contract allows", function()
        assert.are.same({}, failures(dataset.new(sample.load), translator.new))
    end)
end)

-- The data comes from its own generator. Until it is in the tree these tests are pending, never green.
describe("the shipped data", function()
    teardown(ui_env.reset)
    local data = dataset.new()
    local shipped = #data:families() > 0
    local check = shipped and it or pending

    check("has exercises, modules and lessons", function()
        local count = 0
        each_exercise(data, function() count = count + 1 end)
        assert.is_true(count > 0)
        assert.is_true(#data:modules() > 0)
        assert.is_true(#data:modules()[1].lessons > 0)
    end)

    check("has the shape the plugin reads", function()
        local problems = {}
        each_exercise(data, function(exercise, family, level)
            local found = schema.exercise(exercise, family, level)
            if #found > 0 then problems[exercise.id] = found end
        end)
        each_lesson(data, function(lesson, listed)
            local found = lesson_problems(data, lesson, listed)
            if #found > 0 then problems[listed.id] = found end
        end)
        assert.are.same({}, problems)
    end)

    check("holds as many exercises as the index says", function()
        for _, family in ipairs(data:families()) do
            for level, count in ipairs(family.levels) do
                assert.are.equal(count, #data:level(family.id, level), family.id .. " " .. level)
            end
        end
    end)

    check("fits one screen, every exercise and every lesson page", function()
        assert.are.same({}, failures(data, i18n.new))
    end)
end)
