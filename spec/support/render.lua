local controls = require("poker/ui/controls")
local gallery = require("support/gallery")
local interaction = require("poker/ui/interaction")
local navigator = require("poker/ui/navigator")
local page = require("poker/ui/draw/page")
local page_layout = require("poker/ui/page_layout")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")

local render = {}

render.SCREENS = {
    { name = "kindle", width = 600, height = 800, dpi = 167 },
    { name = "hires", width = 1072, height = 1448, dpi = 300 },
}

function render.all_pages(entry, t, screen, asset_dir)
    local l = page_layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi })
    local labels = navigator.labels(t)
    local model = gallery.page_of(entry, t)
    local out, index = {}, 1
    local pages
    repeat
        local canvas = svg_canvas.new(screen.width, screen.height, nil, asset_dir)
        local arranged = page_layout.arrange(canvas, l, model, index, labels)
        page.paint(canvas, l, arranged)
        out[#out + 1] = { canvas = canvas, arranged = arranged, layout = l, index = index }
        pages, index = arranged.pages, index + 1
    until index > pages
    return out
end

-- Paints the table of a model and asserts that every text fits its box and stays on the screen.
function render.assert_table_fits(model, l, screen)
    local luassert = require("luassert")
    local canvas = svg_canvas.new(screen.width, screen.height)
    local state = interaction.new()
    table_view.paint(canvas, l, model, state, controls.build(l, model, state))
    for _, text in ipairs(canvas.texts) do
        luassert.is_false(text.overflow, text.text)
        luassert.is_true(text.x >= 0 and text.x + text.width <= screen.width, text.text)
    end
end

return render
