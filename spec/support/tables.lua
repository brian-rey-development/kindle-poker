local table_layout = require("poker/ui/table_layout")
local presenter = require("poker/ui/presenter")
local translator = require("support/demo/translator")

local tables = {}

tables.SETTINGS = { t = translator.new("es"), coach = true }
tables.SCREENS = {
    { width = 600, height = 800, dpi = 167 },
    { width = 1072, height = 1448, dpi = 300 },
}

function tables.model_of(frame, settings)
    return presenter.table_model(frame.session, frame.state, settings or tables.SETTINGS, frame.turn)
end

function tables.layout_of(screen, opponents)
    return table_layout.compute({
        width = screen.width, height = screen.height, dpi = screen.dpi, opponents = opponents,
    })
end

return tables
