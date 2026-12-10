local assets = require("poker/ui/draw/assets")

return assets.new({ dir = "assets/portraits/", ext = "png", id_pattern = "^ch_%d+$", decoder = assets.BITMAP,
    square = true })
