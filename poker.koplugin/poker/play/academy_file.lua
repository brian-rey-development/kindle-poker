local live = require("poker/academy/live")
local progress = require("poker/academy/progress")
local util = require("poker/core/util")

-- The shape of the saved academy progress. Whatever does not match is dropped, so a damaged entry costs
-- only itself.
local academy_file = {}

local is_count = util.is_count

local function kept(saved, accept)
    local out = {}
    for key, value in pairs(type(saved) == "table" and saved or {}) do
        if type(key) == "string" then out[key] = accept(value) end
    end
    return out
end

local function count(value)
    return is_count(value) and value or nil
end

local function skill(value)
    if type(value) ~= "table" or not (is_count(value.rating) and is_count(value.done) and is_count(value.correct)) then
        return nil
    end
    return { rating = value.rating, done = value.done, correct = value.correct }
end

local function review(value)
    if type(value) ~= "table" or not (is_count(value.due) and is_count(value.step, 1)) then return nil end
    return { due = value.due, step = value.step }
end

local function exam(value)
    if type(value) ~= "table" or not (is_count(value.score) and is_count(value.total, 1)) then return nil end
    return { score = value.score, total = value.total }
end

local function flag(value)
    return value == true or nil
end

-- What a player trained before the academy existed, which only has counts.
function academy_file.from_drills(drills)
    local skills = {}
    for _, family in ipairs(live.FAMILIES) do
        local entry = drills[family]
        if entry then
            skills[family] = { rating = progress.START_RATING, done = entry.done, correct = entry.correct }
        end
    end
    return academy_file.clean({ skills = skills })
end

function academy_file.clean(doc)
    return {
        skills = kept(doc.skills, skill), cursor = kept(doc.cursor, count), review = kept(doc.review, review),
        mistakes = kept(doc.mistakes, count), lessons = kept(doc.lessons, flag), exams = kept(doc.exams, exam),
        streak = count(doc.streak) or 0,
    }
end

return academy_file
