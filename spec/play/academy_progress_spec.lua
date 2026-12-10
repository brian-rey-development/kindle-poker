local academy_file = require("poker/play/academy_file")
local play_env = require("support/play_env")
local progress = require("poker/academy/progress")

describe("the saved academy progress", function()
    it("starts empty for a new player", function()
        local game = play_env.new_game(play_env.backend(20000))
        assert.are.same(progress.empty(), game:academy_progress())
    end)

    it("carries over what was trained before the academy existed", function()
        local backend = play_env.backend(20000)
        local old = play_env.new_game(backend)
        assert(old.settings.store:save_settings({
            preferences = old:preferences(), careers_started = 1, drills = { pot_odds = { done = 1, correct = 1 } },
        }))
        local skill = play_env.new_game(backend):academy_progress().skills.pot_odds
        assert.are.same({ rating = progress.START_RATING, done = 1, correct = 1 }, skill)
    end)

    it("comes back as it was saved", function()
        local backend = play_env.backend(20000)
        local state = progress.answer(progress.empty(),
            { family = "rules", level = 1, correct = false, mistake = "math", today = 5, id = "rules.1.001",
                index = 1 })
        state = progress.exam(progress.read_lesson(state, "lesson.01.01"), "01", 9, 10)
        assert(play_env.new_game(backend):save_academy(state))
        assert.are.same(state, play_env.new_game(backend):academy_progress())
    end)

    it("drops only the entries that are damaged", function()
        local clean = academy_file.clean({
            skills = { rules = { rating = 900, done = 2, correct = 1 }, bad = { rating = "x" } },
            review = { ["rules.1.001"] = { due = 3, step = 1 }, bad = 7 },
            lessons = { ["lesson.01.01"] = true, bad = "yes" },
            exams = "nonsense", streak = -4,
        })
        assert.are.same({ rules = { rating = 900, done = 2, correct = 1 } }, clean.skills)
        assert.are.same({ ["rules.1.001"] = { due = 3, step = 1 } }, clean.review)
        assert.are.same({ ["lesson.01.01"] = true }, clean.lessons)
        assert.are.same({}, clean.exams)
        assert.are.equal(0, clean.streak)
    end)

    it("keeps aside a file it cannot read before writing over it", function()
        local backend = play_env.backend(20000)
        assert(backend.save("academy", { version = 99 }))
        local game = play_env.new_game(backend)
        assert.are.same(progress.empty(), game:academy_progress())
        assert.are.equal(99, backend.load("academy_bad").version)
    end)

    it("keeps the old progress in memory when the disk refuses the save", function()
        local backend = play_env.backend(20000)
        local game = play_env.new_game(backend)
        local before = game:academy_progress()
        backend.save = function() return nil, { code = "save_failed" } end
        assert.is_nil(game:save_academy(progress.read_lesson(before, "lesson.01.01")))
        assert.are.equal(before, game:academy_progress())
    end)
end)
