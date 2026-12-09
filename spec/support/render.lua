local gallery = require("support/gallery")
local navigator = require("poker/ui/navigator")
local page = require("poker/ui/draw/page")
local page_layout = require("poker/ui/page_layout")
local svg_canvas = require("support/svg_canvas")

local render = {}

render.SCREENS = {
    { name = "kindle", width = 600, height = 800, dpi = 167 },
    { name = "hires", width = 1072, height = 1448, dpi = 300 },
}

function render.all_pages(entry, t, screen, project_root)
    local l = page_layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi })
    local labels = navigator.labels(t)
    local model = gallery.page_of(entry, t)
    local out, index = {}, 1
    local pages
    repeat
        local canvas = svg_canvas.new(screen.width, screen.height, project_root)
        local arranged = page_layout.arrange(canvas, l, model, index, labels)
        page.paint(canvas, l, arranged)
        out[#out + 1] = { canvas = canvas, arranged = arranged, layout = l, index = index }
        pages, index = arranged.pages, index + 1
    until index > pages
    return out
end

return render
