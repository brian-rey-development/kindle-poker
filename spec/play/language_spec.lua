local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

local PLAYED_HANDS = 12

local function backend_with_hands(hands)
    local backend = play_env.backend(20000)
    local doc = assert(backend.load("career"))
    doc.career.hands = hands
    assert(backend.save("career", doc))
    return backend
end

local function language_of(backend)
    return play_env.new_game(backend):preferences().language
end

local function save_settings(backend, preferences)
    assert(backend.save("settings", { version = 1, preferences = preferences, drills = {}, careers_started = 1 }))
end

describe("the language preference", function()
    it("is auto on a new install and stays saved", function()
        local backend = memory_storage.new()
        assert.are.equal("auto", language_of(backend))
        assert.are.equal("auto", backend.load("settings").preferences.language)
    end)

    it("keeps Spanish for a player who has played before the language existed", function()
        local backend = backend_with_hands(PLAYED_HANDS)
        save_settings(backend, { coach = true, pause = true, amounts = "money", welcomed = true })
        assert.are.equal("es", language_of(backend))
        assert.are.equal("es", backend.load("settings").preferences.language)
        assert.is_true(backend.load("settings").preferences.coach)
    end)

    it("migrates a player with no settings file at all", function()
        assert.are.equal("es", language_of(backend_with_hands(PLAYED_HANDS)))
    end)

    it("does not turn a new player into a Spanish one after the first hands", function()
        local backend = backend_with_hands(0)
        assert.are.equal("auto", language_of(backend))
        local doc = assert(backend.load("career"))
        doc.career.hands = PLAYED_HANDS
        assert(backend.save("career", doc))
        assert.are.equal("auto", language_of(backend))
    end)

    it("keeps a language the player chose", function()
        local backend = backend_with_hands(PLAYED_HANDS)
        save_settings(backend, { coach = false, pause = true, amounts = "money", welcomed = true, language = "en" })
        assert.are.equal("en", language_of(backend))
    end)

    it("treats a damaged value as missing", function()
        local backend = backend_with_hands(PLAYED_HANDS)
        save_settings(backend, { coach = false, pause = true, amounts = "money", welcomed = true, language = "fr" })
        assert.are.equal("es", language_of(backend))
    end)

    it("accepts only auto, es and en", function()
        local game = play_env.new_game(memory_storage.new())
        for _, value in ipairs({ "es", "en", "auto" }) do
            assert(game:set_preference("language", value))
            assert.are.equal(value, game:preferences().language)
        end
        local _, err = game:set_preference("language", "fr")
        assert.are.equal("unknown_preference", err.code)
        assert.are.equal("auto", game:preferences().language)
        assert.is_nil(game:set_preference("language", true))
    end)
end)
