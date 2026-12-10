local SCRIPT_DIR = arg[0]:match("^(.*)/tools/[^/]*$") or "."
package.path = table.concat({
    SCRIPT_DIR .. "/poker.koplugin/?.lua", SCRIPT_DIR .. "/spec/?.lua", package.path,
}, ";")

local controls = require("poker/ui/controls")
local demo_frames = require("support/demo/frames")
local font_widths = require("support/font_widths")
local gallery = require("support/gallery")
local interaction = require("poker/ui/interaction")
local table_layout = require("poker/ui/table_layout")
local presenter = require("poker/ui/presenter")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local ui_env = require("support/ui_env")
local render = require("support/render")

svg_canvas.measure_with(font_widths.measure)

local ASSET_REF = "assets/"
local DEFAULT_LANGUAGE = "es"
local ARGS_PER_FLAG = 2
local USAGE_EXIT_CODE = 1
local USAGE = "usage: luajit tools/preview.lua [--lang es|en] <outdir>\n"

local function parse_args(args)
    local lang, out_dir = DEFAULT_LANGUAGE, nil
    local index = 1
    while index <= #args do
        if args[index] == "--lang" then
            lang, index = args[index + 1], index + ARGS_PER_FLAG
        else
            out_dir, index = args[index], index + 1
        end
    end
    if not out_dir or (lang ~= "es" and lang ~= "en") then
        io.stderr:write(USAGE)
        os.exit(USAGE_EXIT_CODE)
    end
    return lang, out_dir
end

local lang, out_dir = parse_args(arg)
local env = ui_env.for_language(lang)
local t = env.t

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
    local l = table_layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi,
        opponents = #model.seats })
    local canvas = svg_canvas.new(screen.width, screen.height, nil, ASSET_REF)
    local state = interaction.new()
    table_view.paint(canvas, l, model, state, controls.build(l, model, state))
    write(string.format("%s/table_%s_%s.svg", out_dir, index, screen.name), canvas:to_svg())
end

os.execute('mkdir -p "' .. out_dir .. '/assets"')
os.execute('cp "' .. SCRIPT_DIR .. '"/poker.koplugin/poker/ui/assets/*.svg "' .. out_dir .. '/assets/"')
for _, folder in ipairs({ "portraits", "venues", "actions" }) do
    local target = out_dir .. "/assets/" .. folder
    os.execute('mkdir -p "' .. target .. '"')
    os.execute('cp "' .. SCRIPT_DIR .. '"/poker.koplugin/poker/assets/' .. folder .. '/*.png "' .. target .. '/"')
end
for _, entry in ipairs(gallery.scenes(env.source)) do
    for _, screen in ipairs(render.SCREENS) do preview(entry, screen) end
end
for index, frame in ipairs(demo_frames.frames()) do
    for _, screen in ipairs(render.SCREENS) do preview_table(index, frame, screen) end
end
for index, frame in ipairs(demo_frames.tournament_frames()) do
    for _, screen in ipairs(render.SCREENS) do preview_table("t" .. index, frame, screen) end
end
print("wrote previews to " .. out_dir)
