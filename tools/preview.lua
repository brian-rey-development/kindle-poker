local SCRIPT_DIR = arg[0]:match("^(.*)/tools/[^/]*$") or "."
package.path = table.concat({
    SCRIPT_DIR .. "/poker.koplugin/?.lua", SCRIPT_DIR .. "/spec/?.lua", package.path,
}, ";")

local function absolute(path)
    if path:match("^/") then return path end
    local pipe = io.popen("pwd")
    local cwd = pipe:read("*l")
    pipe:close()
    return cwd .. "/" .. path
end

local gallery = require("support/gallery")
local translator = require("support/demo/translator")
local render = require("support/render")

local out_dir = arg[1]
if not out_dir then
    io.stderr:write("usage: luajit tools/preview.lua <outdir> [en]\n")
    os.exit(1)
end

local t = translator.new(arg[2] or "es")

local function write(path, contents)
    local file = assert(io.open(path, "w"))
    file:write(contents)
    file:close()
end

local function preview(entry, screen)
    for _, rendered in ipairs(render.all_pages(entry, t, screen, absolute(SCRIPT_DIR))) do
        local name = string.format("%s/%s_%s_p%d.svg", out_dir, entry.name, screen.name, rendered.index)
        write(name, rendered.canvas:to_svg())
    end
end

os.execute('mkdir -p "' .. out_dir .. '"')
for _, entry in ipairs(gallery.scenes()) do
    for _, screen in ipairs(render.SCREENS) do preview(entry, screen) end
end
print("wrote previews to " .. out_dir)
