local grade = require("poker/academy/grade")

-- How each card and seat looks in each phase of a puzzle.
local marks = {}

local function picked_cards(state)
    return state.picked or {}
end

local function while_open(state)
    return function(code) return picked_cards(state)[code] and "picked" or nil end
end

-- After a wrong try the player sees which of their touches were wrong, and nothing else of the answer.
local function after_wrong(state, solution)
    return function(code)
        if not picked_cards(state)[code] then return nil end
        return solution.cards[code] and "picked" or "wrong"
    end
end

local function revealed(state, solution)
    local any = next(solution.cards) ~= nil
    return function(code)
        if solution.cards[code] then return "right" end
        if picked_cards(state)[code] then return "wrong" end
        return any and "faded" or nil
    end
end

function marks.cards(state, step)
    if state.phase == "question" then return while_open(state) end
    local solution = grade.solution(step, state.picked)
    if state.phase == "wrong" then return after_wrong(state, solution) end
    return revealed(state, solution)
end

function marks.seats(state, step)
    if state.phase == "question" or step.kind ~= "seat" then return function() return nil end end
    local solution = grade.solution(step)
    local reveal = state.phase ~= "wrong"
    return function(position)
        if reveal and solution.seats[position] then return "right" end
        if position == state.answer then return solution.seats[position] and "right" or "wrong" end
        return nil
    end
end

return marks
