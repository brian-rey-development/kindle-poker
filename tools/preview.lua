local SCRIPT_DIR = arg[0]:match("^(.*)/tools/[^/]*$") or "."
package.path = table.concat({
    SCRIPT_DIR .. "/poker.koplugin/?.lua", SCRIPT_DIR .. "/spec/?.lua", package.path,
}, ";")

local controls = require("poker/ui/controls")
local demo_frames = require("support/demo/frames")
local gallery = require("support/gallery")
local interaction = require("poker/ui/interaction")
local layout = require("poker/ui/layout")
local presenter = require("poker/ui/presenter")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local translator = require("support/demo/translator")
local render = require("support/render")

local ASSET_REF = "assets/"
local out_dir = arg[1]
if not out_dir then
    io.stderr:write("usage: luajit tools/preview.lua <outdir>\n")
    os.exit(1)
end

local t = translator.new("es")

local function write(path, contents)
    local file = assert(io.open(path, "w"))
    file:write(contents)
    file:close()
end

local function preview(entry, screen)
    for _, rendered in ipairs(render.all_pages(entry, t, screen, ASSET_REF)) do
        local name = string.format("%s/%s_%s_p%d.svg", out_dir, entry.name, screen.name, rendered.index)
        write(name, rendered.canvas:to_svg())
    end
end

local function preview_table(index, frame, screen)
    local model = presenter.table_model(frame.session, frame.state, { t = t, coach = true, amounts = "money" },
        frame.turn)
    local l = layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi,
        opponents = #model.seats })
    local canvas = svg_canvas.new(screen.width, screen.height, nil, ASSET_REF)
    local state = interaction.new()
    table_view.paint(canvas, l, model, state, controls.build(l, model, state))
    write(string.format("%s/table_%s_%s.svg", out_dir, index, screen.name), canvas:to_svg())
end

os.execute('mkdir -p "' .. out_dir .. '/assets"')
os.execute('cp "' .. SCRIPT_DIR .. '"/poker.koplugin/poker/ui/assets/*.svg "' .. out_dir .. '/assets/"')
os.execute('mkdir -p "' .. out_dir .. '/assets/portraits"')
os.execute('cp "' .. SCRIPT_DIR .. '"/poker.koplugin/poker/assets/portraits/*.png "' .. out_dir
    .. '/assets/portraits/"')
os.execute('mkdir -p "' .. out_dir .. '/assets/venues"')
os.execute('cp "' .. SCRIPT_DIR .. '"/poker.koplugin/poker/assets/venues/*.png "' .. out_dir .. '/assets/venues/"')
for _, entry in ipairs(gallery.scenes()) do
    for _, screen in ipairs(render.SCREENS) do preview(entry, screen) end
end
for index, frame in ipairs(demo_frames.frames()) do
    for _, screen in ipairs(render.SCREENS) do preview_table(index, frame, screen) end
end
for index, frame in ipairs(demo_frames.tournament_frames()) do
    for _, screen in ipairs(render.SCREENS) do preview_table("t" .. index, frame, screen) end
end
print("wrote previews to " .. out_dir)
