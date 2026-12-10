local grade = require("poker/academy/grade")

local CHOICE = {
    kind = "choice", answer = "a", mark = "As Ah",
    options = { { id = "a" }, { id = "b", mistake = "math", why = { key = "ex.why" } }, { id = "c" } },
}
local CARDS = { kind = "cards", pick = 2, accept = { "As Ah", "Kd Kc" } }
local SEAT = { kind = "seat", accept = { "utg", "mp" } }

local function set(...)
    local out = {}
    for _, code in ipairs({ ... }) do out[code] = true end
    return out
end

describe("grading a choice", function()
    it("accepts only the answer", function()
        assert.is_true(grade.check(CHOICE, "a").correct)
        assert.is_false(grade.check(CHOICE, "b").correct)
    end)

    it("names the cause and the reason of the option that was picked", function()
        local result = grade.check(CHOICE, "b")
        assert.are.equal("math", result.mistake)
        assert.are.equal("ex.why", result.why.key)
    end)

    it("falls back to a concept mistake when the option names no cause", function()
        assert.are.equal("concept", grade.check(CHOICE, "c").mistake)
    end)

    it("marks the cards of the exercise as the solution", function()
        assert.are.same(set("As", "Ah"), grade.solution(CHOICE).cards)
    end)
end)

describe("grading touched cards", function()
    it("accepts any of the valid combinations, in any order", function()
        assert.is_true(grade.check(CARDS, set("Ah", "As")).correct)
        assert.is_true(grade.check(CARDS, set("Kc", "Kd")).correct)
    end)

    it("rejects a mix of two combinations and a short pick", function()
        assert.is_false(grade.check(CARDS, set("As", "Kd")).correct)
        assert.is_false(grade.check(CARDS, set("As")).correct)
    end)

    it("shows the valid combination closest to what was touched", function()
        assert.are.same(set("Kd", "Kc"), grade.solution(CARDS, set("Kd", "2s")).cards)
    end)
end)

describe("grading a seat", function()
    it("accepts every listed position", function()
        assert.is_true(grade.check(SEAT, "mp").correct)
        assert.is_false(grade.check(SEAT, "bb").correct)
        assert.are.same(set("utg", "mp"), grade.solution(SEAT).seats)
    end)
end)
