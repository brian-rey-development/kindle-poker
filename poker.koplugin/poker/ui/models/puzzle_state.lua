local grade = require("poker/academy/grade")
local util = require("poker/core/util")

-- What happens to one exercise as the player touches it. data is { exercise, record(correct, mistake) ->
-- rating change, exam, args }.
local puzzle_state = {}

function puzzle_state.initial()
    return { step = 1, phase = "question", picked = {}, failed = false }
end

function puzzle_state.step(state, data)
    return data.exercise.steps[state.step]
end

function puzzle_state.is_last(state, data)
    return state.step == #data.exercise.steps
end

local function is_over(state)
    return state.phase == "right" or state.phase == "solved"
end

function puzzle_state.done(state, data)
    return is_over(state) and puzzle_state.is_last(state, data)
end

function puzzle_state.picked_count(state)
    local n = 0
    for _ in pairs(state.picked) do n = n + 1 end
    return n
end

-- The exercise counts once: at the first wrong answer, or when the last step is solved without one. Only the
-- answer that counts returns a rating change, so no later screen shows it again.
local function recorded(state, data, result)
    if state.failed then return nil, true end
    if not result.correct then return data.record(false, result.mistake), true end
    if puzzle_state.is_last(state, data) then return data.record(true), false end
    return nil, false
end

local function phase_after(data, correct)
    if correct then return "right" end
    return data.exam and "solved" or "wrong"
end

local function answered(state, data, answer)
    local result = grade.check(puzzle_state.step(state, data), answer)
    local change, failed = recorded(state, data, result)
    return util.merge(state, {
        phase = phase_after(data, result.correct), answer = answer, result = result, failed = failed,
        change = change or false,
    })
end

-- Touching a picked card lets it go. With a single card to pick, a new touch moves the pick.
local function toggled(state, step, code)
    local picked = util.copy(state.picked)
    if picked[code] then
        picked[code] = nil
    elseif step.pick == 1 then
        picked = { [code] = true }
    elseif puzzle_state.picked_count(state) < step.pick then
        picked[code] = true
    end
    return util.merge(state, { picked = picked })
end

local function touched(state, data, id)
    local step = puzzle_state.step(state, data)
    local kind, value = id:match("^(%a+):(.+)$")
    if kind == "card" and step.kind == "cards" then return toggled(state, step, value) end
    if kind == "opt" and step.kind == "choice" then return answered(state, data, value) end
    if kind == "seat" and step.kind == "seat" then return answered(state, data, value) end
    if id == "submit" and step.kind == "cards" and puzzle_state.picked_count(state) == step.pick then
        return answered(state, data, state.picked)
    end
    return state
end

-- Each move answers one state of the screen, so a stale tap cannot skip a step or reveal a solution.
local MOVES = {
    retry = function(state)
        if state.phase ~= "wrong" then return state end
        return util.merge(state, { phase = "question", picked = {} })
    end,
    solve = function(state)
        if state.phase ~= "wrong" then return state end
        return util.merge(state, { phase = "solved", change = false })
    end,
    continue = function(state, data)
        if not is_over(state) or puzzle_state.is_last(state, data) then return state end
        return { step = state.step + 1, phase = "question", picked = {}, failed = state.failed }
    end,
}

function puzzle_state.press(state, data, id)
    if id == "next" and puzzle_state.done(state, data) then
        return state, { effect = "puzzle_next", args = data.args, correct = not state.failed }
    end
    if MOVES[id] then return MOVES[id](state, data) end
    if not id or state.phase ~= "question" then return state end
    return touched(state, data, id)
end

return puzzle_state
