local es = require("poker/i18n/es/ai")

describe("ai translations", function()
    it("stay inside the ai.reason namespace and follow the copy rules", function()
        for key, text in pairs(es) do
            assert.is_truthy(key:find("^ai%.reason%.[%w_]+$"), key)
            assert.is_nil(text:find("!", 1, true), key)
            assert.is_nil(text:find(":", 1, true), key)
            assert.is_nil(text:find("\226\128\148", 1, true), key)
        end
    end)

    it("cover the keys the shared hand fixture already uses", function()
        for _, key in ipairs({ "ai.reason.pair_defends", "ai.reason.overcard_on_board", "ai.reason.beaten" }) do
            assert.is_string(es[key], key)
        end
    end)
end)
