local progress = require("poker/academy/progress")

local TODAY = 100

local function answer(state, correct, extra)
    local result = { family = "rules", level = 1, correct = correct, today = TODAY, id = "rules.1.001", index = 1 }
    for key, value in pairs(extra or {}) do result[key] = value end
    return progress.answer(state, result)
end

describe("the rating", function()
    it("goes up on a right answer and down on a wrong one", function()
        local _, up = answer(progress.empty(), true)
        local _, down = answer(progress.empty(), false)
        assert.is_true(up > 0)
        assert.is_true(down < 0)
    end)

    it("pays more for a harder level", function()
        local _, easy = answer(progress.empty(), true)
        local _, hard = answer(progress.empty(), true, { level = 4 })
        assert.is_true(hard > easy)
    end)

    it("never falls under the floor", function()
        local state = progress.empty()
        for _ = 1, 100 do state = answer(state, false) end
        assert.are.equal(400, progress.skill(state, "rules").rating)
    end)

    it("picks the level the rating has reached, within the levels that exist", function()
        assert.are.equal(1, progress.level_for(400, 5))
        assert.are.equal(1, progress.level_for(949, 5))
        assert.are.equal(2, progress.level_for(950, 5))
        assert.are.equal(5, progress.level_for(5000, 5))
    end)

    it("leaves the progress it was given untouched", function()
        local state = progress.empty()
        answer(state, false, { mistake = "math" })
        assert.are.same(progress.empty(), state)
    end)
end)

describe("the streak and the causes", function()
    it("counts right answers in a row and starts over on a miss", function()
        local state = answer(answer(progress.empty(), true), true)
        assert.are.equal(2, state.streak)
        assert.are.equal(0, answer(state, false).streak)
    end)

    it("counts a cause only for a wrong answer", function()
        local state = answer(progress.empty(), false, { mistake = "math" })
        state = answer(state, true, { mistake = "math" })
        assert.are.equal(1, state.mistakes.math)
    end)
end)

describe("the review queue", function()
    it("brings a missed exercise back the next day", function()
        local state = answer(progress.empty(), false)
        assert.are.same({}, progress.due(state, TODAY))
        assert.are.same({ "rules.1.001" }, progress.due(state, TODAY + 1))
    end)

    it("spaces it out after each time it is solved, then lets it go", function()
        local state = answer(progress.empty(), false)
        state = answer(state, true, { today = TODAY + 1 })
        assert.are.same({}, progress.due(state, TODAY + 3))
        assert.are.equal(1, #progress.due(state, TODAY + 4))
        state = answer(state, true, { today = TODAY + 4 })
        assert.are.equal(1, #progress.due(state, TODAY + 11))
        state = answer(state, true, { today = TODAY + 11 })
        assert.are.equal(0, progress.waiting(state))
    end)

    it("does not queue an exercise solved at the first try", function()
        assert.are.equal(0, progress.waiting(answer(progress.empty(), true)))
    end)

    it("lists the longest overdue first", function()
        local state = answer(progress.empty(), false, { id = "rules.1.002", today = TODAY + 5 })
        state = answer(state, false)
        assert.are.same({ "rules.1.001", "rules.1.002" }, progress.due(state, TODAY + 30))
    end)
end)

describe("the place in a level", function()
    it("moves on and starts over after the last exercise", function()
        local state = progress.empty()
        assert.are.equal(1, progress.next_index(state, "rules", 1, 2))
        state = answer(state, true)
        assert.are.equal(2, progress.next_index(state, "rules", 1, 2))
        state = answer(state, true, { index = 2 })
        assert.are.equal(1, progress.next_index(state, "rules", 1, 2))
    end)
end)

describe("lessons and exams", function()
    it("passes at eight out of ten", function()
        assert.is_false(progress.passed(7, 10))
        assert.is_true(progress.passed(8, 10))
        assert.is_false(progress.passed(0, 0))
    end)

    it("keeps the best score", function()
        local state = progress.exam(progress.empty(), "01", 9, 10)
        assert.are.equal(9, progress.exam(state, "01", 4, 10).exams["01"].score)
    end)

    it("suggests the first skill never tried, then the lowest rated", function()
        local state = answer(progress.empty(), true)
        assert.are.equal("kickers", progress.weakest(state, { "rules", "kickers" }))
        state = answer(state, false, { family = "kickers" })
        assert.are.equal("kickers", progress.weakest(state, { "rules", "kickers" }))
    end)
end)

describe("the review days", function()
    local ID = "rules.1.001"

    it("do not move forward when the exercise is solved again before its day", function()
        local state = answer(answer(progress.empty(), false), true)
        assert.are.same({ due = TODAY + 1, step = 1 }, state.review[ID])
    end)

    it("bring back a miss that was saved while the clock was ahead", function()
        local state = answer(progress.empty(), false, { today = TODAY + 4000 })
        assert.are.same({ ID }, progress.due(state, TODAY))
    end)
end)
