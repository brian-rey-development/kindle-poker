local en = require("poker/i18n/en/ai")
local es = require("poker/i18n/es/ai")

local function placeholders(text)
    local names = {}
    for name in text:gmatch("{(%w+)}") do
        names[#names + 1] = name
    end
    table.sort(names)
    return table.concat(names, ",")
end

describe("ai translations", function()
    it("define the same keys in Spanish and English with the same placeholders", function()
        for key, text in pairs(es) do
            assert.is_string(en[key], "missing in en: " .. key)
            assert.are.equal(placeholders(text), placeholders(en[key]), key)
        end
        for key in pairs(en) do
            assert.is_string(es[key], "missing in es: " .. key)
        end
    end)

    it("stay inside the ai.reason namespace and follow the copy rules", function()
        for _, strings in ipairs({ es, en }) do
            for key, text in pairs(strings) do
                assert.is_truthy(key:find("^ai%.reason%.[%w_]+$"), key)
                assert.is_nil(text:find("!", 1, true), key)
                assert.is_nil(text:find(":", 1, true), key)
                assert.is_nil(text:find("\226\128\148", 1, true), key)
            end
        end
    end)

    it("cover the keys the shared hand fixture already uses", function()
        for _, key in ipairs({ "ai.reason.pair_defends", "ai.reason.overcard_on_board", "ai.reason.beaten" }) do
            assert.is_string(es[key], key)
            assert.is_string(en[key], key)
        end
    end)
end)
