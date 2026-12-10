local action_kinds = require("poker/core/engine/action_kinds")
local icons = require("poker/ui/draw/icons")
local svg_canvas = require("support/svg_canvas")

local ORIGIN = 100
local SIZES = { 14, 29 }
local STROKES = { 2, 4 }

local function recorder()
    local boxes = {}
    local function record(_, box) boxes[#boxes + 1] = box end
    return { fill = record, frame = record, round_fill = record }, boxes
end

local function strays(name, size, stroke)
    local canvas, boxes = recorder()
    icons[name](canvas, ORIGIN, ORIGIN, size, stroke, 0)
    local out, limit = {}, ORIGIN + size + stroke
    for _, box in ipairs(boxes) do
        if box.x < ORIGIN or box.y < ORIGIN or box.x + box.w > limit or box.y + box.h > limit then
            out[#out + 1] = name .. " at size " .. size
        end
    end
    assert.is_true(#boxes > 0, name .. " draws nothing")
    return out
end

describe("icons", function()
    it("stay inside their square, give or take the width of a line", function()
        local out = {}
        for name in pairs(icons) do
            if name ~= "mark" then
                for index, size in ipairs(SIZES) do
                    for _, found in ipairs(strays(name, size, STROKES[index])) do out[#out + 1] = found end
                end
            end
        end
        assert.are.same({}, out)
    end)

    it("have a picture for every action a player can take", function()
        local canvas, missing = svg_canvas.new(600, 800), {}
        for _, kind in pairs(action_kinds) do
            if type(kind) == "string" and not canvas:has_image("action", kind) then missing[#missing + 1] = kind end
        end
        assert.are.same({}, missing)
    end)
end)
