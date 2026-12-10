local rng = require("poker/core/rng")
local serialize = require("academy/serialize")
local MODULES = require("academy/lessons")

local dataset = {}

local SEED = 1
local VERSION = 1
local LEVEL_COUNT = 5
local DEFAULT_COUNTS = { 20, 20, 20, 20, 20 }
local MAX_ATTEMPTS = 3000000
local FAMILIES = {
    require("academy/families/deck"),
    require("academy/families/ranking"),
    require("academy/families/first_hand"),
    require("academy/families/hand_recognition"),
    require("academy/families/hand_compare"),
    require("academy/families/best_five"),
    require("academy/families/kickers"),
    require("academy/families/rules"),
    require("academy/families/positions"),
    require("academy/families/starting_hands"),
    require("academy/families/opening"),
    require("academy/families/stacks"),
    require("academy/families/outs"),
    require("academy/families/chances"),
    require("academy/families/pot_math"),
}

local function signature(family, exercise)
    local own = family.signature and family.signature(exercise)
    return own or serialize.inline(exercise.scene) .. exercise.steps[1].ask.key
end

-- Each exercise is seeded by its own id, so adding more later never changes the published ones.
local function exercise_of(family, level, n, seen)
    local id = string.format("%s.%d.%03d", family.id, level, n)
    local random = rng.derive(SEED, id)
    for _ = 1, MAX_ATTEMPTS do
        local exercise = family.build(level, random, n)
        local key = exercise and signature(family, exercise)
        if exercise and not seen[key] then
            seen[key] = true
            exercise.id = id
            return exercise
        end
    end
    error(id .. ": no exercise found")
end

local function level_of(family, level)
    local list, seen = {}, {}
    for n = 1, (family.counts or DEFAULT_COUNTS)[level] do list[n] = exercise_of(family, level, n, seen) end
    return list
end

local function lesson_of(id, pages)
    local out, texts = {}, 0
    for i, page in ipairs(pages) do
        if type(page) == "string" then
            out[i] = { exercise = page }
        else
            texts = texts + 1
            out[i] = { text = { key = id .. ".p" .. texts }, scene = page.scene }
        end
    end
    return { id = id, title = { key = id .. ".title" }, pages = out }
end

-- Adds one file per lesson and returns the module list the index carries.
local function modules_of(files)
    local modules = {}
    for position, module in ipairs(MODULES) do
        local lessons = {}
        for n, pages in ipairs(module.lessons) do
            local lesson = lesson_of(string.format("lesson.%s.%02d", module.id, n), pages)
            local name = string.format("lesson_%s_%02d", module.id, n)
            files[#files + 1] = { name = name, content = serialize.module(lesson) }
            lessons[n] = { id = lesson.id, title = lesson.title }
        end
        modules[position] = {
            id = module.id, optional = module.optional, families = module.families, lessons = lessons,
        }
    end
    return modules
end

-- Returns every data file as { name, content }, without touching the disk.
function dataset.files()
    local files, index = {}, { version = VERSION, families = {} }
    for position, family in ipairs(FAMILIES) do
        local counts = {}
        for level = 1, LEVEL_COUNT do
            local list = level_of(family, level)
            counts[level] = #list
            files[#files + 1] = { name = family.id .. "_" .. level, content = serialize.module(list) }
        end
        index.families[position] = { id = family.id, levels = counts }
    end
    index.modules = modules_of(files)
    files[#files + 1] = { name = "index", content = serialize.module(index) }
    return files
end

return dataset
