local career_record = require("poker/career/record")
local facts = require("poker/stats/facts")
local koreader_stub = require("support/koreader_stub")
local ladder = require("support/ladder")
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
        env.koreader_language = "es"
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

    local PASSIVE, TIGHT = { "check", "call", "fold" }, { "fold", "check", "call" }
    local calls_every = 4
    local turn_count = 0

    local function play_turns(turns)
        local window = ko.driver.top()
        for _ = 1, turns do
            ko.driver.run_tasks()
            turn_count = turn_count + 1
            if window.model.hand_over then
                ko.driver.tap(window, "next")
            elseif press_any(window, turn_count % calls_every == 0 and PASSIVE or TIGHT) then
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

    it("greets a new career once and then shows the home", function()
        local function welcome(control) return control.go and control.go.effect == "welcome_done" end
        assert.is_true(ko.driver.tap(ko.driver.top(), welcome))
        assert.is_false(ko.driver.tap(ko.driver.top(), welcome))
        assert.is_true(app.game:preferences().welcomed)
    end)

    it("sits at the home game from the venue sheet and lands on the table", function()
        local hub = ko.driver.top()
        assert.is_true(ko.driver.tap(hub, function(control)
            return control.go and control.go.args and control.go.args.venue_id == ladder.HOME
        end))
        local flashes = ko.full_refreshes
        assert.is_true(ko.driver.tap(ko.driver.top(), "sit"))
        assert.are.equal(flashes, ko.full_refreshes)
        local seat = ko.driver.top()
        assert.are.equal("poker_table", seat.name)
        assert.are.equal(1, #ko.windows)
        local career = app.game:career()
        owned = career.bankroll + career.seated.buy_in
    end)

    local function worth(game)
        local career = game:career()
        return career.bankroll + (career.seated and career.seated.buy_in or 0)
    end

    local function nets_of(records)
        local total = 0
        for _, record in ipairs(records) do total = total + facts.summarize(record.events, 1).net end
        return total
    end

    it("plays hands, saving after every action, and keeps every chip", function()
        local saves = backend.saves
        play_turns(MAX_TURNS)
        assert.is_true(backend.saves > saves)
        assert.are.equal(owned, worth(app.game))
    end)

    local function career_writes_during(step)
        local save, writes = backend.save, {}
        backend.save = function(name, ...)
            local ok = save(name, ...)
            if name == "career" then writes[#writes + 1] = backend.files.career end
            return ok
        end
        step()
        backend.save = save
        return writes
    end

    it("survives a failing bot step with a message and keeps only the hero action in the saved game", function()
        local window = ko.driver.top()
        ko.driver.run_tasks()
        flaky = true
        assert.is_not_nil(press_any(window, PASSIVE))
        ko.driver.tap(window, "accept")
        local shown, saved_with_hero_action = #ko.messages, backend.files.career
        local writes = career_writes_during(ko.driver.run_tasks)
        flaky = false
        assert.is_true(#ko.messages > shown)
        assert.is_truthy(ko.messages[#ko.messages]:find("Algo salió mal", 1, true))
        assert.are.equal(0, #writes)
        assert.are.equal(saved_with_hero_action, backend.files.career)
        assert.are.equal(window, ko.driver.top())
        play_turns(6)
        assert.are.equal(owned, worth(app.game))
    end)

    it("rebuilds the table from the last save when settling a hand fails, and no chip is lost", function()
        local original, shown = career_record.apply, #ko.messages
        career_record.apply = function()
            career_record.apply = original
            error("settle broke")
        end
        local turns = 0
        while #ko.messages == shown and turns < MAX_TURNS do
            play_turns(1)
            turns = turns + 1
        end
        career_record.apply = original
        assert.is_true(#ko.messages > shown)
        local reloaded = play_env.new_game(memory_storage.copy_of(backend))
        assert.are.equal(owned, worth(reloaded))
        assert.are.equal("poker_table", ko.driver.top().name)
        play_turns(6)
        assert.are.equal(owned, worth(app.game))
    end)

    it("keeps a throwing tap handler inside the screen and unlocks the table", function()
        local window = ko.driver.top()
        local shown = #ko.messages
        local original = window.on_menu
        window.on_menu = function() error("menu broke") end
        assert.has_no.errors(function() ko.driver.tap(window, "menu") end)
        window.on_menu = original
        assert.is_true(#ko.messages > shown)
        assert.is_false(window.locked)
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
        assert.are.equal(owned + nets_of(app.game:records()), app.game:career().bankroll)
        assert.is_true(ko.driver.tap(result, function(control) return control.go and control.go.reset == "home" end))
        assert.are.equal("home", ko.driver.top().nav:frame().name)
        local flashes = ko.full_refreshes
        ko.driver.top():onBack()
        assert.are.equal(flashes + 1, ko.full_refreshes)
        assert.are.equal(0, #ko.windows)
        assert.are.equal(LANDSCAPE, ko.screen:getRotationMode())
        local event = ko.events[#ko.events]
        assert.are.same({ "SetRotationMode", { LANDSCAPE } }, { event.name, event.args })
        assert.are.same({}, leaked(before))
    end)

    local function open_app(storage)
        local env = play_env.deps(storage)
        env.koreader_language = "es"
        return require("poker/ui/app").open(env)
    end

    local function sit_at_home()
        local hub = ko.driver.top()
        ko.driver.tap(hub, function(control) return control.go and control.go.args
            and control.go.args.venue_id == ladder.HOME end)
        ko.driver.tap(ko.driver.top(), "sit")
    end

    it("picks a table up where it was left after the app is killed mid hand", function()
        local live = open_app(backend)
        sit_at_home()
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

    local function coached_table()
        while ko.driver.top() do ko.driver.top():onClose() end
        local storage = memory_storage.new()
        local game = play_env.new_game(storage)
        assert(game:set_preference("coach", true))
        assert(game:set_preference("welcomed", true))
        local live = open_app(storage)
        sit_at_home()
        return live, storage, ko.driver.top()
    end

    it("shows the hands of this table over it and goes back to the same table", function()
        local live, _, window = coached_table()
        play_turns(8)
        assert.is_true(ko.driver.tap(window, "menu"))
        ko.driver.select(ko.driver.top(), "Manos en esta mesa")
        local hands = ko.driver.top()
        assert.are.equal("history", hands.nav:frame().name)
        local data = hands.nav:frame().data
        assert.is_true(#data.summaries > 0)
        assert.are.equal(#live.game:records(), data.game.hands)
        hands:onBack()
        assert.are.equal(window, ko.driver.top())
    end)

    it("stays at the table with a warning when the save that closes it fails", function()
        local live, storage, window = coached_table()
        local shown = #ko.messages
        storage.failing = true
        assert.is_true(ko.driver.tap(window, "menu"))
        ko.driver.select(ko.driver.top(), "Salir de la mesa")
        storage.failing = false
        assert.is_true(#ko.messages > shown)
        assert.are.equal("poker_table", ko.driver.top().name)
        assert.is_not_nil(live.game:career().seated)
        assert.is_not_nil(live.game:resume_info())
    end)

    it("paints the hero's turn before the coach advice and fills the coach zone afterwards", function()
        local _, _, window = coached_table()
        local guard = 30
        while not window.model.hero.to_act and guard > 0 do
            guard = guard - 1
            table.remove(ko.tasks, 1)()
        end
        assert.is_true(window.model.hero.to_act)
        assert.is_nil(window.model.hero.coach)
        local painted = ko.repaints
        table.remove(ko.tasks, 1)()
        assert.is_table(window.model.hero.coach)
        assert.are.equal(painted + 1, ko.repaints)
    end)

    it("opens a position bubble from a badge and closes it with a tap that acts on nothing", function()
        local _, _, window = coached_table()
        local guard = 30
        while not window.model.hero.to_act and guard > 0 do
            guard = guard - 1
            table.remove(ko.tasks, 1)()
        end
        local badge = window.layout.hero.badge
        local painted = ko.repaints
        window:onTap(nil, { pos = { x = badge.x + 4, y = badge.y + 4 } })
        assert.is_table(window.bubble)
        assert.are.equal(painted + 1, ko.repaints)
        local action = window.controls[1].rect
        window:onTap(nil, { pos = { x = action.x + 4, y = action.y + 4 } })
        assert.is_nil(window.bubble)
        assert.is_false(window.locked)
        assert.is_true(ko.driver.tap(window, "help"))
        assert.are.equal(6, #window.bubble.items)
        window:onTap(nil, { pos = { x = 1, y = 1 } })
        assert.is_nil(window.bubble)
    end)

    local function hero_turn_table()
        local _, storage, window = coached_table()
        local guard = 30
        while not window.model.hero.to_act and guard > 0 do
            guard = guard - 1
            table.remove(ko.tasks, 1)()
        end
        assert.is_true(window.model.hero.to_act)
        return storage, window
    end

    local function assert_folded_after_kill(storage)
        local resumed = assert(play_env.new_game(memory_storage.copy_of(storage)):resume())
        assert.is_false(resumed:hero_turn())
        local folds = 0
        for _, event in ipairs(resumed.hand.log) do
            if event.type == "acted" and event.seat == 1 and event.action == "fold" then folds = folds + 1 end
        end
        assert.are.equal(1, folds)
    end

    it("writes a hero action as soon as it is made, so a kill before any queued task cannot undo it", function()
        local storage, window = hero_turn_table()
        local saves = storage.saves
        window.on_submit({ type = "fold" })
        assert.are.equal(saves + 1, storage.saves)
        assert_folded_after_kill(storage)
    end)

    it("keeps a hero action when the table closes before the queued tasks run", function()
        local storage, window = hero_turn_table()
        window.on_submit({ type = "fold" })
        window:onClose()
        assert_folded_after_kill(storage)
    end)

    it("keeps a hero action when painting it throws", function()
        local storage, window = hero_turn_table()
        local show = window.show_model
        window.show_model = function()
            window.show_model = show
            error("paint broke")
        end
        window.on_submit({ type = "fold" })
        assert_folded_after_kill(storage)
    end)

    it("writes nothing more when the Kindle goes to sleep after a hero action", function()
        local storage, window = hero_turn_table()
        window.on_submit({ type = "fold" })
        local saves = storage.saves
        window:onSuspend()
        assert.are.equal(saves, storage.saves)
    end)

    it("writes nothing when the Kindle goes to sleep and nothing changed", function()
        local _, storage, window = coached_table()
        local saves = storage.saves
        window:onSuspend()
        assert.are.equal(saves, storage.saves)
    end)
end)
