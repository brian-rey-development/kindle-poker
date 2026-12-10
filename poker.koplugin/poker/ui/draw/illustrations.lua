local assets = require("poker/ui/draw/assets")

return assets.new({ dir = "assets/venues/", ext = "png", id_pattern = "^[a-z][a-z0-9_]*$",
    decoder = assets.BITMAP })
