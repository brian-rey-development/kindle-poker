local i18n = require("poker/i18n/init")
local strings = require("support/demo/strings")

local translator = {}

function translator.new(lang)
    return i18n.new(lang or i18n.GAME_LANGUAGE, strings[lang or i18n.GAME_LANGUAGE])
end

return translator
