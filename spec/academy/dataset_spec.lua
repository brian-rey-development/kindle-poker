local dataset = require("poker/academy/dataset")
local live = require("poker/academy/live")
local rng = require("poker/core/rng")
local sample = require("support/academy_sample")
local schema = require("poker/academy/schema")
local translator = require("support/demo/translator")

local SEEDS = 40

local function counting_loader(loads)
    return function(name)
        loads[name] = (loads[name] or 0) + 1
        return sample.load(name)
    end
end

describe("reading the dataset", function()
    it("lists the families and finds an exercise by its id", function()
        local data = dataset.new(sample.load)
        assert.are.equal(4, #data:families())
        local found = data:find("best_five.1.002")
        assert.are.equal("best_five", found.family)
        assert.are.equal(1, found.level)
        assert.are.equal(2, found.index)
    end)

    it("reports an id the data does not have", function()
        local data = dataset.new(sample.load)
        for _, id in ipairs({ "best_five.1.999", "nothing.1.001", "garbage" }) do
            local found, err = data:find(id)
            assert.is_nil(found)
            assert.are.equal("unknown_exercise", err.code)
        end
    end)

    it("reads a level file once while it is the one in use", function()
        local loads = {}
        local data = dataset.new(counting_loader(loads))
        data:level("best_five", 1)
        data:level("best_five", 1)
        assert.are.equal(1, loads.best_five_1)
    end)

    it("lists the modules without opening any lesson", function()
        local loads = {}
        local data = dataset.new(counting_loader(loads))
        assert.are.equal(2, #data:modules())
        assert.are.equal(2, #data:module("01").lessons)
        assert.are.same({ index = 1 }, loads)
    end)

    it("reads a lesson by its place in the module", function()
        local data = dataset.new(sample.load)
        assert.are.equal("lesson.01.02", data:lesson("01", 2).id)
        assert.is_nil(data:lesson("01", 3))
    end)

    it("raises on a broken file instead of reading it as removed", function()
        local path = "poker/academy/data/broken_1"
        package.preload[path] = function() error("unexpected symbol") end
        assert.has_error(function() dataset.new():level("broken", 1) end)
        package.preload[path] = nil
    end)

    it("is empty, not broken, when no data ships", function()
        local data = dataset.new(function() return nil end)
        assert.are.same({}, data:families())
        assert.are.same({}, data:level("rules", 1))
        assert.are.same({}, data:modules())
    end)
end)

describe("the shape of the data", function()
    it("accepts the sample exercises and lessons", function()
        local data = dataset.new(sample.load)
        for _, family in ipairs(data:families()) do
            for _, exercise in ipairs(data:level(family.id, 1)) do
                assert.are.same({}, schema.exercise(exercise, family.id, 1), exercise.id)
            end
        end
        for number = 1, #data:module("01").lessons do
            assert.are.same({}, schema.lesson(data:lesson("01", number)))
        end
    end)

    it("says what is wrong with a broken exercise", function()
        local broken = {
            id = "rules.1.001", scene = { hero = "As As" },
            steps = { { kind = "cards", pick = 1, accept = { "Kd" } } },
        }
        local problems = table.concat(schema.exercise(broken, "rules", 1), "\n")
        assert.is_truthy(problems:find("repeats As", 1, true))
        assert.is_truthy(problems:find("does not show", 1, true))
        assert.is_truthy(problems:find("needs an ask key", 1, true))
    end)
end)

describe("the exercises made on the device", function()
    local t = translator.new("es")

    for _, family in ipairs(live.FAMILIES) do
        it("have the shape of the dataset for " .. family, function()
            for seed = 1, SEEDS do
                local exercise = live.exercise(family, rng.new(seed), t)
                exercise.id = family .. "." .. live.LEVEL .. ".001"
                assert.are.same({}, schema.exercise(exercise, family, live.LEVEL), "seed " .. seed)
            end
        end)
    end
end)
