local action_kinds = require("poker/core/engine/action_kinds")
local cards = require("poker/core/cards")
local scene = require("poker/academy/scene")
local progress = require("poker/academy/progress")
local util = require("poker/core/util")

-- The shape of the dataset, written down once. The specs run it over every data file, and the plugin
-- trusts what passed.
local schema = {}

local MIN_OPTIONS, MAX_OPTIONS = 2, 5
local MAX_BOARD, MIN_BOARD = 5, 3
local MAX_HANDS = 2
local ACTIONS = util.set_of({
    action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL, action_kinds.BET, action_kinds.RAISE,
    action_kinds.ALL_IN,
})
local POSITIONS = util.set_of(scene.POSITIONS)
local CAUSES = util.set_of(progress.MISTAKES)

local function add(problems, ok, what)
    if not ok then problems[#problems + 1] = what end
    return ok
end

local function is_text(value)
    return type(value) == "table" and type(value.key) == "string"
end

local function check_codes(problems, text, where)
    for _, code in ipairs(scene.codes(text)) do
        add(problems, cards.parse(code) ~= nil, where .. " has the bad card " .. code)
    end
end

local function check_table(problems, spec)
    add(problems, POSITIONS[spec.hero], "table.hero is not a position")
    add(problems, type(spec.blinds) == "table" and #spec.blinds == 2, "table.blinds needs two amounts")
    add(problems, util.is_count(spec.stack, 1), "table.stack needs an amount")
    for _, action in ipairs(spec.actions or {}) do
        add(problems, POSITIONS[action[1]] and ACTIONS[action[2]], "table.actions has a bad action")
    end
end

local function check_unique(problems, shown)
    local seen = {}
    for _, code in ipairs(scene.cards(shown)) do
        add(problems, not seen[code], "the scene repeats " .. code)
        seen[code] = true
    end
end

function schema.scene(problems, shown)
    if not add(problems, type(shown) == "table", "the scene is missing") then return end
    local board = #scene.codes(shown.board)
    add(problems, board == 0 or (board >= MIN_BOARD and board <= MAX_BOARD), "the board needs 3 to 5 cards")
    add(problems, #(shown.hands or {}) <= MAX_HANDS, "a scene shows two hands at most")
    check_codes(problems, shown.board, "board")
    check_codes(problems, shown.hero, "hero")
    for _, hand in ipairs(shown.hands or {}) do
        add(problems, type(hand.id) == "string", "a hand needs an id")
        check_codes(problems, hand.cards, "hands")
    end
    check_unique(problems, shown)
    if shown.table then check_table(problems, shown.table) end
end

local function in_scene(problems, text, shown, where)
    local drawn = util.set_of(scene.cards(shown))
    for _, code in ipairs(scene.codes(text)) do
        add(problems, drawn[code], where .. " names " .. code .. " which the scene does not show")
    end
end

local function check_choice(problems, step, shown)
    local options = step.options or {}
    add(problems, #options >= MIN_OPTIONS and #options <= MAX_OPTIONS, "choice needs 2 to 5 options")
    local ids = {}
    for _, option in ipairs(options) do
        add(problems, type(option.id) == "string" and not ids[option.id], "options need distinct ids")
        add(problems, is_text(option.label), "an option needs a label key")
        add(problems, option.mistake == nil or CAUSES[option.mistake], "unknown mistake cause")
        ids[option.id or ""] = true
    end
    add(problems, ids[step.answer], "answer is not one of the options")
    in_scene(problems, step.mark, shown, "mark")
end

local function check_cards(problems, step, shown)
    add(problems, util.is_count(step.pick, 1), "cards needs pick")
    add(problems, #(step.accept or {}) > 0, "cards needs accept")
    for _, combination in ipairs(step.accept or {}) do
        add(problems, #scene.codes(combination) == step.pick, "accept does not have pick cards")
        in_scene(problems, combination, shown, "accept")
    end
end

local function check_seat(problems, step, shown)
    add(problems, shown.table ~= nil, "seat needs a table in the scene")
    add(problems, #(step.accept or {}) > 0, "seat needs accept")
    for _, position in ipairs(step.accept or {}) do
        add(problems, POSITIONS[position], "accept has an unknown position")
    end
end

local STEP_CHECKS = { choice = check_choice, cards = check_cards, seat = check_seat }

function schema.step(problems, step, shown)
    local check = STEP_CHECKS[step.kind]
    if not add(problems, check, "unknown step kind " .. tostring(step.kind)) then return end
    add(problems, is_text(step.ask), "a step needs an ask key")
    add(problems, is_text(step.explain), "a step needs an explain key")
    check(problems, step, shown or {})
end

-- The list of what is wrong with an exercise, empty when it is fine.
function schema.exercise(exercise, family, level)
    local problems = {}
    local prefix = family .. "." .. level .. "."
    add(problems, tostring(exercise.id):sub(1, #prefix) == prefix, "the id does not start with " .. prefix)
    schema.scene(problems, exercise.scene)
    add(problems, #(exercise.steps or {}) > 0, "an exercise needs steps")
    for _, step in ipairs(exercise.steps or {}) do schema.step(problems, step, exercise.scene) end
    return problems
end

local function check_page(problems, page)
    add(problems, page.exercise ~= nil or is_text(page.text), "a lesson page needs text or an exercise")
    if page.scene then schema.scene(problems, page.scene) end
end

function schema.lesson(lesson)
    local problems = {}
    add(problems, type(lesson.id) == "string", "a lesson needs an id")
    add(problems, is_text(lesson.title), "a lesson needs a title key")
    add(problems, #(lesson.pages or {}) > 0, "a lesson needs pages")
    for _, page in ipairs(lesson.pages or {}) do check_page(problems, page) end
    return problems
end

return schema
