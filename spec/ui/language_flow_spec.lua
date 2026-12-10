local format = require("poker/ui/format")
local koreader_stub = require("support/koreader_stub")
local ladder = require("support/ladder")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

local CYCLE = "cycle:language"

describe("changing the language from the settings", function()
    local ko, app, backend, clears, original_clear, ko_canvas

    local function settings_window()
        app:show_hub("settings")
        return ko.driver.top()
    end

    local function cycle()
        local window = ko.driver.top()
        assert.is_true(ko.driver.tap(window, CYCLE))
        return ko.driver.top()
    end

    setup(function()
        ko = koreader_stub.install()
        ko_canvas = require("poker/ui/draw/ko_canvas")
    end)

    before_each(function()
        for index = #ko.windows, 1, -1 do table.remove(ko.windows, index) end
        rawset(_G, "G_reader_settings", { readSetting = function() return "es_ES" end })
        backend = memory_storage.new()
        local env = play_env.deps(backend)
        env.koreader_language = "es_ES"
        app = require("poker/ui/app").open(env)
        clears, original_clear = 0, ko_canvas.clear_cache
        ko_canvas.clear_cache = function(...)
            clears = clears + 1
            return original_clear(...)
        end
    end)

    after_each(function()
        ko_canvas.clear_cache = original_clear
        rawset(_G, "G_reader_settings", nil)
        format.set_language("es")
    end)

    it("starts in the language of KOReader when the preference is auto", function()
        assert.are.equal("es", app.language)
        assert.are.equal("Vos", app.t("ui.hero.name"))
    end)

    it("cycles auto, es and en and reopens the settings in place of the old one", function()
        local first = settings_window()
        local open_windows = #ko.windows
        local after_es = cycle()
        assert.are_not.equal(first, after_es)
        assert.are.equal("settings", after_es.nav:frame().name)
        assert.are.equal("es", app.game:preferences().language)
        assert.are.equal(open_windows, #ko.windows)
        local after_en = cycle()
        assert.are.equal("en", app.game:preferences().language)
        assert.are.equal("en", app.language)
        assert.are.equal("You", app.t("ui.hero.name"))
        assert.are.equal("USD 1,240.50", format.money(124050))
        assert.are.equal("settings", after_en.nav:frame().name)
        assert.are.equal(open_windows, #ko.windows)
        cycle()
        assert.are.equal("auto", app.game:preferences().language)
        assert.are.equal("es", app.language)
        assert.are.equal("USD 1.240,50", format.money(124050))
    end)

    it("clears the text caches on every change and saves the choice", function()
        settings_window()
        cycle()
        assert.are.equal(1, clears)
        assert.are.equal("es", backend.load("settings").preferences.language)
    end)

    it("keeps the text caches when a screen closes", function()
        local window = settings_window()
        require("ui/uimanager"):close(window)
        assert.are.equal(0, clears)
    end)

    it("tells the menu entry the new language", function()
        local menu_language = require("poker/platform/language")
        settings_window()
        cycle()
        cycle()
        assert.are.equal("en", menu_language.effective())
    end)

    it("blocks the change while a table is open and keeps the language", function()
        assert(app.game:sit(ladder.HOME, ladder.HOME_BUY_IN))
        local window = settings_window()
        assert.is_true(ko.driver.tap(window, CYCLE))
        assert.are.equal("auto", app.game:preferences().language)
        assert.are.equal("settings", ko.driver.top().nav:frame().name)
    end)
end)
