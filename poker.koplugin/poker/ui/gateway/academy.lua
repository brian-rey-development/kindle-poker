local exam = require("poker/ui/gateway/academy_exam")
local progress = require("poker/academy/progress")
local puzzles = require("poker/ui/gateway/academy_puzzles")
local util = require("poker/core/util")

-- The data of the academy screens, and the effects they ask for.
local academy = {}

local function skills_of(deps, state)
    local out = {}
    for index, family in ipairs(puzzles.families(deps)) do
        out[index] = util.merge(progress.skill(state, family), { family = family })
    end
    return out
end

local function read_count(state, lessons)
    local count = 0
    for _, lesson in ipairs(lessons) do
        if state.lessons[lesson.id] then count = count + 1 end
    end
    return count
end

local function status_of(deps, state, module)
    local best = state.exams[module.id]
    return {
        module = module.id, optional = module.optional == true, lessons = module.lessons,
        read = read_count(state, module.lessons), total = #module.lessons,
        best = best, size = exam.size(deps, module.id),
        passed = best ~= nil and progress.passed(best.score, best.total),
    }
end

-- Whether the module after this one may open. One with no exam only asks for its lessons, and an optional
-- one never holds the next back.
local function cleared(entry)
    return entry.optional or entry.passed or (entry.size == 0 and entry.read == entry.total)
end

local function modules_of(deps, state)
    local out, open = {}, true
    for index, module in ipairs(deps.academy:modules()) do
        local entry = status_of(deps, state, module)
        entry.open = open
        out[index] = entry
        open = open and cleared(entry)
    end
    return out
end

local function started_after(modules, index)
    for later = index + 1, #modules do
        if modules[later].read > 0 then return true end
    end
    return false
end

-- The modules worth recommending. An optional one drops out once the player has started a later one.
local function worth_studying(modules)
    local out = {}
    for index, entry in ipairs(modules) do
        if entry.open and not (entry.optional and started_after(modules, index)) then out[#out + 1] = entry end
    end
    return out
end

local function next_lesson(state, modules)
    for _, entry in ipairs(modules) do
        for number, lesson in ipairs(entry.lessons) do
            if not state.lessons[lesson.id] then
                return { kind = "lesson", module = entry.module, number = number, title = lesson.title }
            end
        end
    end
    return nil
end

local function pending_exam(modules)
    for _, entry in ipairs(modules) do
        if entry.size > 0 and entry.read == entry.total and not entry.passed then
            return { kind = "exam", module = entry.module }
        end
    end
    return nil
end

-- What to do next, in the order of a study session: review what was missed, read, take the exam, practise.
local function recommended(deps, state, modules, due)
    if due > 0 then return { kind = "review", count = due } end
    local list = worth_studying(modules)
    return next_lesson(state, list) or pending_exam(list)
        or { kind = "skill", family = progress.weakest(state, puzzles.families(deps)) }
end

local function home(deps)
    local state = deps.game:academy_progress()
    local modules = modules_of(deps, state)
    local due = #progress.due(state, deps.today())
    local solved = 0
    for _, skill in pairs(state.skills) do solved = solved + skill.correct end
    return {
        modules = modules, due = due, waiting = progress.waiting(state), streak = state.streak, solved = solved,
        skills = #puzzles.families(deps), next = recommended(deps, state, modules, due),
    }
end

local function lesson_entries(state, lessons)
    local out, open = {}, true
    for index, lesson in ipairs(lessons) do
        local read = state.lessons[lesson.id] == true
        out[index] = { title = lesson.title, read = read, open = open or read }
        open = read
    end
    return out
end

local function result_of(args)
    if not args.score then return nil end
    return { score = args.score, total = args.total, passed = progress.passed(args.score, args.total) }
end

local function module_data(deps, args)
    local module = deps.academy:module(args.module)
    if not module then return util.fail("unknown_module", args.module) end
    local state = deps.game:academy_progress()
    local status = status_of(deps, state, module)
    return {
        module = module.id, lessons = lesson_entries(state, module.lessons), result = result_of(args),
        exam = { open = status.size > 0 and status.read == status.total, size = status.size,
            best = status.best, passed = status.passed },
    }
end

-- A question of a lesson counts the first time it is answered, and never when the lesson is read again.
local function counting_once(record, counted)
    return function(...)
        if counted then return nil end
        counted = true
        return record(...)
    end
end

local function lesson_page(deps, page, read)
    if not page.exercise then return page end
    local found = deps.academy:find(page.exercise)
    if not found then return nil end
    local puzzle = puzzles.from_dataset(deps, found, { lesson = true })
    return { puzzle = util.merge(puzzle, { record = counting_once(puzzle.record, read) }) }
end

local function lesson_data(deps, args)
    local lesson = deps.academy:lesson(args.module, args.number)
    if not lesson then return util.fail("unknown_lesson", args.number) end
    local read, pages = deps.game:academy_progress().lessons[lesson.id] == true, {}
    for _, page in ipairs(lesson.pages) do pages[#pages + 1] = lesson_page(deps, page, read) end
    if #pages == 0 then return util.fail("unknown_lesson", args.number) end
    return { id = lesson.id, title = lesson.title, pages = pages }
end

local function mistakes_of(state)
    local out = {}
    for _, cause in ipairs(progress.MISTAKES) do
        if state.mistakes[cause] then out[#out + 1] = { cause = cause, count = state.mistakes[cause] } end
    end
    return out
end

local function profile_data(deps)
    local state = deps.game:academy_progress()
    return { skills = skills_of(deps, state), mistakes = mistakes_of(state),
        weakest = progress.weakest(state, puzzles.families(deps)) }
end

function academy.loaders(deps)
    return {
        academy = function() return home(deps) end,
        practice = function() return { skills = skills_of(deps, deps.game:academy_progress()) } end,
        module = function(args) return module_data(deps, args) end,
        lesson = function(args) return lesson_data(deps, args) end,
        profile = function() return profile_data(deps) end,
        puzzle = puzzles.loader(deps),
    }
end

function academy.effects(deps)
    return {
        puzzle_next = function(outcome, nav) return exam.next(deps, outcome, nav) end,
        start_exam = function(outcome) return exam.start(deps, outcome.module) end,
        lesson_done = function(outcome)
            puzzles.save(deps, progress.read_lesson(deps.game:academy_progress(), outcome.id))
            return { back = true }
        end,
    }
end

return academy
