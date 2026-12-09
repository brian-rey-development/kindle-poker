local koreader_stub = require("support/koreader_stub")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")
local random_play = require("support/random_play")

random_play.install_evaluator()

local LANDSCAPE, UPRIGHT = 1, 0
local MAX_TURNS = 40

local function globals_now()
    local keys = {}
    for key in pairs(_G) do keys[key] = true end
    return keys
end

local function leaked(before)
    local out = {}
    for key in pairs(_G) do
        if not before[key] then out[#out + 1] = key end
    end
    return out
end

describe("the plugin on KOReader's screens", function()
    local ko, app, flaky, before, owned
    local backend = memory_storage.new()
    local clock = play_env.stepping_clock()

    setup(function()
        ko = koreader_stub.install()
        rawset(_G, "G_reader_settings", { readSetting = function() return "es_ES" end })
        before = globals_now()
        local env = play_env.deps(backend)
        env.clock = { now_ms = function()
            if flaky then error("clock broke") end
            return clock.now_ms()
        end }
        env.language = "es"
        app = require("poker/ui/app").open(env)
    end)

    teardown(function()
        rawset(_G, "G_reader_settings", nil)
    end)

    local function press_any(window, ids)
        for _, id in ipairs(ids) do
            if ko.driver.tap(window, id) then return id end
        end
    end

    local function play_turns(turns)
        local window = ko.driver.top()
        for _ = 1, turns do
            ko.driver.run_tasks()
            if window.model.hand_over then
                ko.driver.tap(window, "next")
            elseif press_any(window, { "check", "call", "fold" }) then
                ko.driver.tap(window, "accept")
            end
        end
    end

    it("opens the career hub in portrait with the screen turned upright", function()
        local hub = ko.driver.top()
        assert.are.equal("poker_page", hub.name)
        assert.are.equal(UPRIGHT, ko.screen:getRotationMode())
        assert.are.same({}, ko.messages)
    end)

    it("sits at the bar from the venue sheet and lands on the table", function()
        local hub = ko.driver.top()
        assert.is_true(ko.driver.tap(hub, function(control)
            return control.go and control.go.args and control.go.args.venue_id == "bar"
        end))
        assert.is_true(ko.driver.tap(ko.driver.top(), "sit"))
        local seat = ko.driver.top()
        assert.are.equal("poker_table", seat.name)
        assert.are.equal(1, #ko.windows)
        local career = app.game:career()
        owned = career.bankroll + career.seated.buy_in
    end)

    it("plays hands, saving after every action, and keeps every chip", function()
        local saves = backend.saves
        play_turns(MAX_TURNS)
        assert.is_true(backend.saves > saves)
        local career = app.game:career()
        assert.are.equal(owned, career.bankroll + career.seated.buy_in)
    end)

    it("survives a failing step with a message and leaves the saved game intact", function()
        local window = ko.driver.top()
        ko.driver.run_tasks()
        local saved = memory_storage.copy_of(backend)
        flaky = true
        assert.is_not_nil(press_any(window, { "check", "call", "fold" }))
        ko.driver.tap(window, "accept")
        ko.driver.run_tasks()
        flaky = false
        assert.is_true(#ko.messages >= 1)
        assert.is_truthy(ko.messages[1]:find("Algo salió mal", 1, true))
        assert.are.equal(window, ko.driver.top())
        assert.is_not_nil(saved.files.career)
        play_turns(6)
        assert.is_not_nil(app.game:career().seated)
    end)

    it("draws again after the Kindle sleeps and wakes", function()
        local window = ko.driver.top()
        local drawn = ko.repaints
        window:onSuspend()
        window:onResume()
        assert.is_true(ko.repaints > drawn)
    end)

    it("leaves from the menu to the session result and hands the original orientation back", function()
        local window = ko.driver.top()
        assert.is_true(ko.driver.tap(window, "menu"))
        ko.driver.select(ko.driver.top(), "Salir de la mesa")
        local result = ko.driver.top()
        assert.are.equal("poker_page", result.name)
        assert.is_nil(app.game:career().seated)
        assert.is_true(ko.driver.tap(result, function(control) return control.go and control.go.reset == "home" end))
        assert.are.equal("home", ko.driver.top().nav:frame().name)
        ko.driver.top():onBack()
        assert.are.equal(0, #ko.windows)
        assert.are.equal(LANDSCAPE, ko.screen:getRotationMode())
        assert.are.same({}, leaked(before))
    end)

    local function open_app(storage)
        local env = play_env.deps(storage)
        env.language = "es"
        return require("poker/ui/app").open(env)
    end

    local function sit_at_bar()
        local hub = ko.driver.top()
        ko.driver.tap(hub, function(control) return control.go and control.go.args
            and control.go.args.venue_id == "bar" end)
        ko.driver.tap(ko.driver.top(), "sit")
    end

    it("picks a table up where it was left after the app is killed mid hand", function()
        local live = open_app(backend)
        sit_at_bar()
        play_turns(5)
        local seated, hand = live.game:career().seated, live.game:resume_info().hand_number
        local killed = memory_storage.copy_of(backend)
        while ko.driver.top() do ko.driver.top():onClose() end
        local reopened = open_app(killed)
        assert.is_true(ko.driver.tap(ko.driver.top(), function(control)
            return control.go and control.go.effect == "resume"
        end))
        assert.are.equal("poker_table", ko.driver.top().name)
        assert.are.equal(seated.buy_in, reopened.game:career().seated.buy_in)
        assert.is_true(reopened.game:resume_info().hand_number >= hand)
    end)
end)
