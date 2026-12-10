-- Writes the academy dataset. Run it from the repository root with: luajit tools/academy/generate.lua
package.path = "poker.koplugin/?.lua;tools/?.lua;" .. package.path

local dataset = require("academy/dataset")

local OUTPUT = "poker.koplugin/poker/academy/data/"

for _, file in ipairs(dataset.files()) do
    local handle = assert(io.open(OUTPUT .. file.name .. ".lua", "w"))
    handle:write(file.content)
    handle:close()
end
print("academy data written to " .. OUTPUT)
