local koreader_stub = require("support/koreader_stub")

local MAIN = "poker.koplugin/main.lua"
local META = "poker.koplugin/_meta.lua"

local function with_settings(koreader_language)
    rawset(_G, "G_reader_settings", { readSetting = function() return koreader_language end })
end

describe("the language outside the game", function()
    local saved_doc, original_storage, original_app

    local function fake_storage()
        return { load = function() return saved_doc end }
    end

    before_each(function()
        saved_doc = nil
        original_storage, original_app = package.loaded["poker/platform/storage"], package.loaded["poker/ui/app"]
        package.loaded["poker/platform/storage"] = fake_storage()
        package.loaded["poker/platform/language"] = nil
    end)

    after_each(function()
        package.loaded["poker/platform/storage"] = original_storage
        package.loaded["poker/ui/app"] = original_app
        package.loaded["poker/platform/language"] = nil
        rawset(_G, "G_reader_settings", nil)
    end)

    it("follows KOReader while the saved preference is auto or missing", function()
        local language = require("poker/platform/language")
        with_settings("es_AR")
        assert.are.equal("es", language.effective())
        saved_doc = { preferences = { language = "auto" } }
        assert.are.equal("es", language.effective())
        with_settings("de_DE")
        assert.are.equal("en", language.effective())
    end)

    it("prefers the saved language over KOReader's", function()
        local language = require("poker/platform/language")
        with_settings("es_ES")
        saved_doc = { preferences = { language = "en" } }
        assert.are.equal("en", language.effective())
    end)

    it("falls back to English when there is no KOReader setting and the file is unreadable", function()
        package.loaded["poker/platform/storage"] = { load = function() error("disk") end }
        local language = require("poker/platform/language")
        rawset(_G, "G_reader_settings", nil)
        assert.are.equal("en", language.effective())
    end)

    describe("the plugin entry", function()
        local ko

        setup(function() ko = koreader_stub.install() end)

        local function menu_entry()
            local items = {}
            dofile(MAIN).addToMainMenu(nil, items)
            return items.poker
        end

        it("writes the menu entry in the resolved language each time it is drawn", function()
            local entry = menu_entry()
            assert.is_nil(entry.text)
            assert.are.equal("Poker", entry.text_func())
        end)

        it("reports a failed open in the resolved language", function()
            package.loaded["poker/ui/app"] = { open = function() error("broken") end }
            saved_doc = { preferences = { language = "en" } }
            local shown = #ko.messages
            menu_entry().callback()
            assert.are.equal(shown + 1, #ko.messages)
            assert.are.equal(require("poker/i18n/en/ui")["ui.app.open_failed"], ko.messages[#ko.messages])
            saved_doc = { preferences = { language = "es" } }
            menu_entry().callback()
            assert.are.equal(require("poker/i18n/es/ui")["ui.app.open_failed"], ko.messages[#ko.messages])
        end)
    end)

    describe("the plugin description", function()
        it("is written in Spanish for Spanish KOReader and in English otherwise", function()
            with_settings("es_ES")
            assert.is_truthy(dofile(META).description:find("sin conexión", 1, true))
            with_settings("fr_FR")
            assert.is_truthy(dofile(META).description:find("Offline", 1, true))
            rawset(_G, "G_reader_settings", nil)
            assert.is_truthy(dofile(META).description:find("Offline", 1, true))
        end)
    end)
end)
