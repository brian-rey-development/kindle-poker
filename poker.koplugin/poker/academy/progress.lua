local util = require("poker/core/util")

local progress = {}

progress.START_RATING = 800
progress.PASS_SHARE = 0.8
progress.FLOOR_RATING = 400

local LEVEL_STEP = 150
local K_FACTOR = 32
local ELO_SCALE = 400
-- Days until a failed exercise comes back, then until it comes back again after each time it is solved.
local REVIEW_DAYS = { 1, 3, 7 }

progress.MISTAKES = { "concept", "reading", "math", "applying" }

function progress.empty()
    return { skills = {}, cursor = {}, review = {}, mistakes = {}, lessons = {}, exams = {}, streak = 0 }
end

function progress.skill(state, family)
    return state.skills[family] or { rating = progress.START_RATING, done = 0, correct = 0 }
end

function progress.level_rating(level)
    return progress.START_RATING + (level - 1) * LEVEL_STEP
end

-- The level whose rating is the highest one the player has reached.
function progress.level_for(rating, levels)
    local reached = math.floor((rating - progress.START_RATING) / LEVEL_STEP) + 1
    return util.clamp(reached, 1, levels)
end

local function expected(rating, level)
    return 1 / (1 + 10 ^ ((progress.level_rating(level) - rating) / ELO_SCALE))
end

local function rated(skill, level, correct)
    local change = util.round(K_FACTOR * ((correct and 1 or 0) - expected(skill.rating, level)))
    local rating = math.max(progress.FLOOR_RATING, skill.rating + change)
    return { rating = rating, done = skill.done + 1, correct = skill.correct + (correct and 1 or 0) },
        rating - skill.rating
end

-- An entry further ahead than its own interval was saved while the clock was wrong, so it counts as due.
local function is_due(entry, today)
    return entry.due <= today or entry.due > today + (REVIEW_DAYS[entry.step] or 0)
end

-- Solving an exercise again before its day does not move it forward, so the intervals stay days apart.
local function reviewed(entry, correct, today)
    if not correct then return { due = today + REVIEW_DAYS[1], step = 1 } end
    if entry and not is_due(entry, today) then return entry end
    if not entry or not REVIEW_DAYS[entry.step + 1] then return nil end
    return { due = today + REVIEW_DAYS[entry.step + 1], step = entry.step + 1 }
end

local function with(map, key, value)
    local out = util.copy(map)
    out[key] = value
    return out
end

local function counted(mistakes, cause)
    if not cause then return mistakes end
    return with(mistakes, cause, (mistakes[cause] or 0) + 1)
end

-- result is { family, level, correct, mistake, today, id, index }. id puts a failed exercise in the review
-- queue, and index remembers how far the player got in that level. Both are missing for generated exercises.
-- Returns the new progress and the change of rating.
function progress.answer(state, result)
    local skill, change = rated(progress.skill(state, result.family), result.level, result.correct)
    local out = util.merge(state, {
        skills = with(state.skills, result.family, skill),
        mistakes = counted(state.mistakes, not result.correct and result.mistake or nil),
        streak = result.correct and state.streak + 1 or 0,
    })
    if result.id then
        out.review = with(state.review, result.id, reviewed(state.review[result.id], result.correct, result.today))
    end
    if result.index then out.cursor = with(state.cursor, result.family .. "." .. result.level, result.index) end
    return out, change
end

-- The place of the next exercise of a level that has count of them. It starts over after the last.
function progress.next_index(state, family, level, count)
    return (state.cursor[family .. "." .. level] or 0) % count + 1
end

-- The ids to review today, the longest overdue first.
function progress.due(state, today)
    local out = {}
    for id, entry in pairs(state.review) do
        if is_due(entry, today) then out[#out + 1] = id end
    end
    table.sort(out, function(a, b)
        local first, second = state.review[a].due, state.review[b].due
        if first ~= second then return first < second end
        return a < b
    end)
    return out
end

function progress.waiting(state)
    local count = 0
    for _ in pairs(state.review) do count = count + 1 end
    return count
end

-- Drops an exercise the data no longer has.
function progress.forget(state, id)
    return util.merge(state, { review = with(state.review, id, nil) })
end

function progress.read_lesson(state, id)
    return util.merge(state, { lessons = with(state.lessons, id, true) })
end

function progress.passed(score, total)
    return total > 0 and score >= math.ceil(total * progress.PASS_SHARE)
end

-- Keeps the best score of the module exam.
function progress.exam(state, module, score, total)
    local best = state.exams[module]
    if best and best.score >= score then return state end
    return util.merge(state, { exams = with(state.exams, module, { score = score, total = total }) })
end

-- The family to train next, which is the first never tried and otherwise the one with the lowest rating.
function progress.weakest(state, families)
    local best, best_rating
    for _, family in ipairs(families) do
        if not state.skills[family] then return family end
        local rating = state.skills[family].rating
        if not best_rating or rating < best_rating then best, best_rating = family, rating end
    end
    return best
end

return progress
