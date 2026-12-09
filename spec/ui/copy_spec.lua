local PREFIX = "^ui%."
local LANGUAGES = { "es", "en" }
local FORBIDDEN = { { "!", "exclamation mark" }, { "\226\128\148", "em dash" }, { ": ", "colon in prose" } }

local function strings_of(lang)
    return dofile("poker.koplugin/poker/i18n/" .. lang .. "/ui.lua")
end

describe("ui copy", function()
    it("has the same keys in Spanish and English", function()
        local es, en = strings_of("es"), strings_of("en")
        for key in pairs(es) do assert.is_not_nil(en[key], "missing in en " .. key) end
        for key in pairs(en) do assert.is_not_nil(es[key], "missing in es " .. key) end
    end)

    it("keeps to the house style, with no exclamation marks, em dashes or colons", function()
        for _, lang in ipairs(LANGUAGES) do
            for key, text in pairs(strings_of(lang)) do
                assert.is_truthy(key:find(PREFIX), key)
                for _, rule in ipairs(FORBIDDEN) do
                    assert.is_nil(text:find(rule[1], 1, true), lang .. " " .. key .. " has " .. rule[2])
                end
            end
        end
    end)
end)
