local format = require("poker/ui/format")
local hand_record = require("poker/stats/hand_record")
local i18n = require("poker/i18n/init")
local locale = require("poker/i18n/locale")
local memory_storage = require("support/memory_storage")
local numbers = require("poker/coach/numbers")

describe("locale numbers", function()
    it("writes money with the separators of each language", function()
        assert.are.equal("USD 1.240,50", locale.money("es", 124050))
        assert.are.equal("USD 1,240.50", locale.money("en", 124050))
        assert.are.equal("-USD 0,05", locale.money("es", -5))
        assert.are.equal("-USD 0.05", locale.money("en", -5))
    end)

    it("groups chips and decimals per language", function()
        assert.are.equal("12.345.678", locale.chips("es", 12345678))
        assert.are.equal("12,345,678", locale.chips("en", 12345678))
        assert.are.equal("-1,240", locale.chips("en", -1240))
        assert.are.equal("2,5", locale.decimal("es", 2.5, 1))
        assert.are.equal("2.50", locale.decimal("en", 2.5, 2))
    end)

    it("writes percents with the decimal mark of each language", function()
        assert.are.equal("68%", locale.percent("es", 0.68))
        assert.are.equal("22,5%", locale.percent("es", 0.225, 1))
        assert.are.equal("22.5%", locale.percent("en", 0.225, 1))
    end)

    it("leaves the ordinal bare in Spanish and suffixes it in English", function()
        assert.are.equal("4", locale.ordinal("es", 4))
        assert.are.equal("1.201", locale.ordinal("es", 1201))
        assert.are.equal("1,201st", locale.ordinal("en", 1201))
        local expected = { [1] = "1st", [2] = "2nd", [3] = "3rd", [4] = "4th", [11] = "11th", [12] = "12th",
            [13] = "13th", [21] = "21st", [22] = "22nd", [23] = "23rd", [101] = "101st", [111] = "111th",
            [112] = "112th", [113] = "113th" }
        for n, text in pairs(expected) do assert.are.equal(text, locale.ordinal("en", n)) end
    end)
end)

describe("format with a current language", function()
    after_each(function() format.set_language("es") end)

    it("starts in Spanish and follows set_language", function()
        assert.are.equal("USD 1.240,50", format.money(124050))
        format.set_language("en")
        assert.are.equal("USD 1,240.50", format.money(124050))
        assert.are.equal("1,240", format.chips(1240))
        assert.are.equal("22.5%", format.percent(0.225, 1))
        assert.are.equal("1.5", format.decimal(1.5, 1))
        assert.are.equal("3rd", format.ordinal(3))
    end)

    it("writes blinds with the currency once in both languages", function()
        assert.are.equal("USD 0,25/0,50", format.blinds(25, 50, true))
        format.set_language("en")
        assert.are.equal("USD 0.25/0.50", format.blinds(25, 50, true))
        assert.are.equal("25/50", format.blinds(25, 50, false))
    end)
end)

describe("tagged values in messages", function()
    local extra = { ["x.tags"] = "{a} {b} {c} {d} {e}" }
    local params = {
        a = { chips = 1240 }, b = { pct = 0.4 }, c = { dec = 2.5, digits = 1 }, d = { ord = 4 }, e = { bb = 12.5 },
    }

    it("formats each tag with the language of the translator", function()
        assert.are.equal("1.240 40 2,5 4 12,5", i18n.new("es", extra)("x.tags", params))
        assert.are.equal("1,240 40 2.5 4th 12.5", i18n.new("en", extra)("x.tags", params))
    end)

    it("formats a percent with decimals when digits are given", function()
        local t = i18n.new("en", { ["x.p"] = "{p}%" })
        assert.are.equal("22.5%", t("x.p", { p = { pct = 0.225, digits = 1 } }))
    end)

    it("still renders plain strings and numbers saved by older records", function()
        local t = i18n.new("es", { ["x.old"] = "{a} {b}" })
        assert.are.equal("1.240 40", t("x.old", { a = "1.240", b = 40 }))
    end)

    it("keeps a placeholder with no value and shows an unknown tag as text", function()
        local t = i18n.new("es", { ["x.miss"] = "{a} {b}" })
        assert.are.equal("{a} {b}", t("x.miss", {}))
        assert.is_string(t("x.miss", { a = { nope = 1 }, b = 1 }))
    end)

    it("matches the tables the coach produces", function()
        local t = i18n.new("en", { ["x.coach"] = "{c} chips, {p}%, {b} bb" })
        local text = t("x.coach", { c = numbers.chips(1240), p = numbers.pct(0.4), b = numbers.big_blinds(125, 10) })
        assert.are.equal("1,240 chips, 40%, 12.5 bb", text)
    end)
end)

describe("i18n.resolve", function()
    it("keeps an explicit language", function()
        assert.are.equal("en", i18n.resolve("en", "es_ES"))
        assert.are.equal("es", i18n.resolve("es", "en_US"))
    end)

    it("maps auto to Spanish for any es code and to English otherwise", function()
        for _, code in ipairs({ "es", "es_ES", "es_AR", "es-419", "ES" }) do
            assert.are.equal("es", i18n.resolve("auto", code), code)
        end
        for _, code in ipairs({ "en_US", "pt_BR", "est", "" }) do
            assert.are.equal("en", i18n.resolve("auto", code), code)
        end
        assert.are.equal("en", i18n.resolve("auto", nil))
    end)

    it("treats an unknown preference as auto", function()
        assert.are.equal("es", i18n.resolve("fr", "es_ES"))
        assert.are.equal("en", i18n.resolve(nil, nil))
    end)
end)

describe("a saved review with tagged numbers", function()
    it("survives the file and reads in the language of the day it is opened", function()
        local explain = { key = "x.saved", params = { need = numbers.pct(0.4), amount = numbers.chips(1240) } }
        local record = hand_record.with_review({ id = 1 }, { { street = "flop", explain = explain } })
        local backend = memory_storage.new()
        assert(backend.save("history", record))
        local loaded = assert(backend.load("history")).review[1].explain
        local extra = { ["x.saved"] = "{need}% for {amount}" }
        assert.are.equal("40% for 1.240", i18n.new("es", extra)(loaded.key, loaded.params))
        assert.are.equal("40% for 1,240", i18n.new("en", extra)(loaded.key, loaded.params))
    end)
end)

describe("placements in the shipped texts", function()
    it("read as an ordinal in English and as a bare number after N.º in Spanish", function()
        local params = { place = { ord = 4 }, players = "12", venue = "Club" }
        assert.are.equal("You finished 4th of 12 at Club", i18n.new("en")("ui.session.title_place", params))
        assert.are.equal("Terminaste N.º 4 de 12 en Club", i18n.new("es")("ui.session.title_place", params))
    end)
end)

