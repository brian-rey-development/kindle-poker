local assets = require("poker/ui/draw/assets")

local SUIT_FILES = { [0] = "club", [1] = "diamond", [2] = "heart", [3] = "spade" }

return assets.new({ dir = "ui/assets/", ext = "svg", names = SUIT_FILES, decoder = assets.SVG })
