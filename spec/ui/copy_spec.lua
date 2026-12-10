local PREFIX = "^ui%."
local FORBIDDEN = { { "!", "exclamation mark" }, { "\226\128\148", "em dash" }, { ": ", "colon in prose" } }

local function strings_of()
    return dofile("poker.koplugin/poker/i18n/es/ui.lua")
end

describe("ui copy", function()
    it("keeps to the house style, with no exclamation marks, em dashes or colons", function()
        for key, text in pairs(strings_of()) do
            assert.is_truthy(key:find(PREFIX), key)
            for _, rule in ipairs(FORBIDDEN) do
                assert.is_nil(text:find(rule[1], 1, true), key .. " has " .. rule[2])
            end
        end
    end)
end)
