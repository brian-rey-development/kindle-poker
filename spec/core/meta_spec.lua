local language_code = require("poker/i18n/language_code")

local META = "poker.koplugin/_meta.lua"
local SHARED_RULE = "poker/i18n/language_code"
local CODES = { "es", "ES", "es_AR", "es-ES", "est", "en_US", "fr_FR", "" }

-- A plugin manager or launcher reads _meta.lua with nothing of the plugin loaded or reachable.
local function load_alone()
    local path, loaded = package.path, package.loaded[SHARED_RULE]
    package.path, package.loaded[SHARED_RULE] = "", nil
    local ok, meta = pcall(dofile, META)
    package.path, package.loaded[SHARED_RULE] = path, loaded
    assert(ok, meta)
    return meta
end

describe("_meta.lua", function()
    after_each(function()
        rawset(_G, "G_reader_settings", nil)
    end)

    it("loads without the plugin on package.path", function()
        assert.are.equal("Poker", load_alone().fullname)
    end)

    it("picks the language by the same rule as the game", function()
        for _, code in ipairs(CODES) do
            rawset(_G, "G_reader_settings", { readSetting = function() return code end })
            local spanish = load_alone().description:find("sin conexión", 1, true) ~= nil
            assert.are.equal(language_code.is_spanish(code), spanish, code)
        end
    end)
end)
