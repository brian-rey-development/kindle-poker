local koreader_stub = require("support/koreader_stub")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

local function is_answer(control)
    return type(control.id) == "string" and control.id:find("^opt:") ~= nil
end

describe("the academy on the Kindle screen", function()
    local ko, app, window, now

    setup(function()
        ko = koreader_stub.install()
    end)

    before_each(function()
        for index = #ko.windows, 1, -1 do table.remove(ko.windows, index) end
        app = require("poker/ui/app").open(play_env.deps(memory_storage.new()))
        app:show_hub("academy")
        window, now = ko.driver.top(), 0
        window.now_ms = function() return now end
        window:apply(window.nav:apply({ to = "puzzle", args = { mode = "skill", family = "pot_odds" } }))
    end)

    local function phase()
        return window.nav:frame().state.phase
    end

    it("ignores the second half of a double tap, so it cannot answer the next exercise", function()
        assert.is_true(ko.driver.tap(window, is_answer))
        if phase() == "wrong" then
            now = now + 1000
            assert.is_true(ko.driver.tap(window, "solve"))
        end
        now = now + 1000
        assert.is_true(ko.driver.tap(window, "next"))
        assert.are.equal("question", phase())
        now = now + 100
        assert.is_true(ko.driver.tap(window, is_answer))
        assert.are.equal("question", phase())
        now = now + 1000
        ko.driver.tap(window, is_answer)
        assert.are_not.equal("question", phase())
    end)

    it("reads its data again after the Kindle wakes up", function()
        local reloads = 0
        local reload = window.nav.reload
        window.nav.reload = function(...)
            reloads = reloads + 1
            return reload(...)
        end
        window:onSuspend()
        window:onResume()
        assert.are.equal(1, reloads)
    end)
end)
