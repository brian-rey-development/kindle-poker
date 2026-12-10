local scene = require("poker/academy/scene")
local util = require("poker/core/util")

local grade = {}

-- The cause counted when the exercise does not name one.
local DEFAULT_MISTAKE = { choice = "concept", cards = "reading", seat = "concept" }

function grade.option(step, id)
    for _, option in ipairs(step.options or {}) do
        if option.id == id then return option end
    end
    return nil
end

local function overlap(codes, picked)
    local count = 0
    for _, code in ipairs(codes) do
        if picked[code] then count = count + 1 end
    end
    return count
end

-- Several sets of cards can be right, so the one closest to what the player touched is the one shown.
local function closest(step, picked)
    local best, best_count
    for _, combination in ipairs(step.accept) do
        local codes = scene.codes(combination)
        local count = overlap(codes, picked)
        if not best_count or count > best_count then best, best_count = codes, count end
    end
    return best
end

local function matches_cards(step, picked)
    local total = 0
    for _ in pairs(picked) do total = total + 1 end
    for _, combination in ipairs(step.accept) do
        local codes = scene.codes(combination)
        if #codes == total and overlap(codes, picked) == total then return true end
    end
    return false
end

local CHECKS = {
    choice = function(step, answer) return answer == step.answer end,
    seat = function(step, answer) return util.set_of(step.accept)[answer] == true end,
    cards = matches_cards,
}

-- answer is an option id, a position, or the set of touched card codes, by the kind of the step.
function grade.check(step, answer)
    if CHECKS[step.kind](step, answer) then return { correct = true } end
    local option = step.kind == "choice" and grade.option(step, answer) or nil
    return {
        correct = false,
        mistake = option and option.mistake or DEFAULT_MISTAKE[step.kind],
        why = option and option.why or nil,
    }
end

-- What the screen marks as right once the step is over, as sets of card codes and of positions.
function grade.solution(step, picked)
    if step.kind == "cards" then return { cards = util.set_of(closest(step, picked or {})), seats = {} } end
    if step.kind == "seat" then return { cards = {}, seats = util.set_of(step.accept) } end
    return { cards = util.set_of(scene.codes(step.mark)), seats = {} }
end

return grade
