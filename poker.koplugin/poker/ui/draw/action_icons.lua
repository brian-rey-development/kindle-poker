local assets = require("poker/ui/draw/assets")

return assets.new({ dir = "assets/actions/", ext = "png", id_pattern = "^[a-z_]+$", decoder = assets.BITMAP,
    square = true })
