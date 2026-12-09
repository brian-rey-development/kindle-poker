local i18n = require("poker/i18n/init")
local strings = require("support/demo/strings")

local translator = {}

function translator.new(lang)
    return i18n.new(lang, strings[lang])
end

return translator
