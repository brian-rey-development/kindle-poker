local i18n = require("poker/i18n/init")

describe("translator", function()
    it("fills the placeholders and leaves unknown keys as they are", function()
        local t = i18n.new("es", { ["test.greeting"] = "Hola {name}, son {amount}." })
        assert.are.equal("Hola Rocio, son 50.", t("test.greeting", { name = "Rocio", amount = 50 }))
        assert.are.equal("test.missing", t("test.missing"))
    end)
end)
