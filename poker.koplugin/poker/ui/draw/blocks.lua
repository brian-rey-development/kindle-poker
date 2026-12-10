local dashboard = require("poker/ui/draw/blocks/dashboard")
local gauge = require("poker/ui/draw/blocks/gauge")
local input = require("poker/ui/draw/blocks/input")
local media = require("poker/ui/draw/blocks/media")
local rows = require("poker/ui/draw/blocks/rows")
local scene = require("poker/ui/draw/blocks/scene")
local tabs = require("poker/ui/draw/blocks/tabs")
local text = require("poker/ui/draw/blocks/text")
local values = require("poker/ui/draw/blocks/values")

local blocks = {}

local MODULES = { text, rows, input, media, gauge, tabs, values, dashboard, { scene = scene } }
local KINDS = {
    "heading", "text", "hero", "fact", "stat", "row",
    "button", "button_row", "stepper", "cards", "chart", "picture", "bar", "tabs", "chevron_row",
    "pair", "amount", "line", "columns", "segments", "session", "tab_bar", "scene",
}

for _, kind in ipairs(KINDS) do
    for _, module in ipairs(MODULES) do
        if module[kind] then blocks[kind] = module[kind] end
    end
end

return blocks
