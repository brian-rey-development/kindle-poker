local es = require("poker/i18n/es/engine")
local en = require("poker/i18n/en/engine")
local i18n = require("poker/i18n/init")

local function placeholders(text)
    local names = {}
    for name in text:gmatch("{(%w+)}") do
        names[#names + 1] = name
    end
    table.sort(names)
    return table.concat(names, ",")
end

describe("engine translations", function()
    it("define the same keys in Spanish and English with the same placeholders", function()
        for key, text in pairs(es) do
            assert.is_string(en[key], "missing in en: " .. key)
            assert.are.equal(placeholders(text), placeholders(en[key]), key)
        end
        for key in pairs(en) do
            assert.is_string(es[key], "missing in es: " .. key)
        end
    end)

    it("stay inside the engine namespace and follow the copy rules", function()
        for _, strings in ipairs({ es, en }) do
            for key, text in pairs(strings) do
                assert.is_truthy(key:find("^engine%.[%w_.]+$"), key)
                assert.is_nil(text:find("!", 1, true), key)
                assert.is_nil(text:find(":", 1, true), key)
                assert.is_nil(text:find("\226\128\148", 1, true), key)
            end
        end
    end)

    it("interpolate through the shared translator", function()
        local t = i18n.new("es")
        assert.are.equal("Rocio paga 50.", t("engine.event.call", { name = "Rocio", amount = 50 }))
        assert.are.equal("The flop comes.", i18n.new("en")("engine.event.street_flop"))
    end)
end)
