local dashboard = require("poker/ui/draw/blocks/dashboard")
local input = require("poker/ui/draw/blocks/input")
local list = require("poker/ui/draw/blocks/list")
local media = require("poker/ui/draw/blocks/media")
local text = require("poker/ui/draw/blocks/text")
local widgets = require("poker/ui/draw/blocks/widgets")

local blocks = {}

local MODULES = { text, list, input, media, widgets, dashboard }
local KINDS = {
    "heading", "text", "hero", "fact", "stat", "row", "hand_row", "hand_cards", "dock", "gap", "rule",
    "button", "button_row", "stepper", "cards", "chart", "picture", "bar", "split_bar", "tabs", "chevron_row", "badges",
    "pair", "amount", "line", "columns", "segments", "session", "tab_bar",
}

for _, kind in ipairs(KINDS) do
    for _, module in ipairs(MODULES) do
        if module[kind] then blocks[kind] = module[kind] end
    end
end

return blocks
