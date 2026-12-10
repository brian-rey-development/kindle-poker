local PREFIX = "^ui%."
local FORBIDDEN = { { "!", "exclamation mark" }, { "\226\128\148", "em dash" }, { ": ", "colon in prose" } }
local LANGUAGES = { "es", "en" }

local function strings_of(lang)
    return dofile("poker.koplugin/poker/i18n/" .. lang .. "/ui.lua")
end

describe("ui copy", function()
    for _, lang in ipairs(LANGUAGES) do
        it("keeps to the house style in " .. lang .. ", with no exclamation marks, em dashes or colons", function()
            for key, text in pairs(strings_of(lang)) do
                assert.is_truthy(key:find(PREFIX), key)
                for _, rule in ipairs(FORBIDDEN) do
                    assert.is_nil(text:find(rule[1], 1, true), key .. " has " .. rule[2])
                end
            end
        end)
    end
end)
