local effects = require("poker/ui/gateway/effects")
local live = require("poker/academy/live")
local progress = require("poker/academy/progress")
local util = require("poker/core/util")

-- Picks the exercise a puzzle screen shows and records how it went.
local puzzles = {}

-- first_hand follows one hand street by street, so its levels are not a difficulty and it only makes
-- sense inside its lesson.
local LESSON_ONLY = { first_hand = true }

-- The skills to practise. The families of the dataset first, then the ones made on the device.
function puzzles.families(deps)
    local out = {}
    for _, family in ipairs(deps.academy:families()) do
        if not LESSON_ONLY[family.id] then out[#out + 1] = family.id end
    end
    for _, family in ipairs(live.FAMILIES) do out[#out + 1] = family end
    return out
end

function puzzles.save(deps, state)
    effects.assert_saved(deps.game:save_academy(state))
end

local function recorder(deps, info)
    return function(correct, mistake)
        local result = util.merge(info, { correct = correct, mistake = mistake, today = deps.today() })
        local state, change = progress.answer(deps.game:academy_progress(), result)
        puzzles.save(deps, state)
        return change
    end
end

-- found is what dataset:find returns. Only practice moves the place the player reached in a level, so
-- extra.practice is left out by exams, lessons and reviews.
function puzzles.from_dataset(deps, found, extra)
    extra = extra or {}
    return util.merge({
        exercise = found.exercise, family = found.family, level = found.level,
        record = recorder(deps, { family = found.family, level = found.level, id = found.exercise.id,
            index = extra.practice and found.index or nil }),
    }, extra)
end

local function generated(deps, family)
    return {
        exercise = live.exercise(family, deps.new_rng(), deps.t), family = family,
        record = recorder(deps, { family = family, level = live.LEVEL }),
    }
end

-- The level that suits the player, or the closest one that has exercises.
local function stocked_level(levels, rating)
    local wanted = progress.level_for(rating, math.max(#levels, 1))
    for distance = 0, #levels do
        if (levels[wanted - distance] or 0) > 0 then return wanted - distance end
        if (levels[wanted + distance] or 0) > 0 then return wanted + distance end
    end
    return nil
end

local function by_skill(deps, args)
    if live.is_live(args.family) then return generated(deps, args.family) end
    local family = deps.academy:family(args.family)
    if not family then return util.fail("unknown_family", args.family) end
    local state = deps.game:academy_progress()
    local level = stocked_level(family.levels, progress.skill(state, family.id).rating)
    if not level then return util.fail("unknown_exercise", family.id) end
    local index = progress.next_index(state, family.id, level, family.levels[level])
    local exercise = deps.academy:level(family.id, level)[index]
    if not exercise then return util.fail("unknown_exercise", family.id) end
    return puzzles.from_dataset(deps, { exercise = exercise, family = family.id, level = level, index = index },
        { practice = true })
end

-- The oldest exercise due that the data still has, and the progress without the ones it dropped.
local function first_known(deps, state)
    for _, id in ipairs(progress.due(state, deps.today())) do
        local found = deps.academy:find(id)
        if found then return found, state end
        state = progress.forget(state, id)
    end
    return nil, state
end

-- The next exercise to review, if any. Ids the data no longer has leave the queue on the way.
function puzzles.next_review(deps)
    local before = deps.game:academy_progress()
    local found, after = first_known(deps, before)
    if after ~= before then puzzles.save(deps, after) end
    return found
end

local function by_review(deps)
    local found = puzzles.next_review(deps)
    if not found then return util.fail("nothing_due") end
    return puzzles.from_dataset(deps, found)
end

-- The score is saved with the last answer, so going back after it cannot lose the exam.
local function closing_exam(deps, args, record)
    return function(correct, mistake)
        local change = record(correct, mistake)
        local score = args.score + (correct and 1 or 0)
        puzzles.save(deps, progress.exam(deps.game:academy_progress(), args.module, score, #args.picks))
        return change
    end
end

local function by_exam(deps, args)
    local place = args.picks[args.at]
    local exercise = deps.academy:level(place.family, place.level)[place.index]
    if not exercise then return util.fail("unknown_exercise", place.family) end
    local found = { exercise = exercise, family = place.family, level = place.level }
    local data = puzzles.from_dataset(deps, found, { exam = { n = args.at, total = #args.picks } })
    if args.at < #args.picks then return data end
    return util.merge(data, { record = closing_exam(deps, args, data.record) })
end

local MODES = { skill = by_skill, review = by_review, exam = by_exam }

-- A screen reloads its data after the Kindle sleeps, and must find the same exercise again. Only one puzzle
-- is ever open, so only the last one is kept.
function puzzles.loader(deps)
    local shown = util.memo(1)
    return function(args)
        local kept = shown.peek(args)
        if kept then return kept end
        local data, err = MODES[args.mode](deps, args)
        if not data then return nil, err end
        local made = util.merge(data, { args = args })
        shown.put(args, made)
        return made
    end
end

return puzzles
