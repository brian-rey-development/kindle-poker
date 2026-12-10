local controls = require("poker/ui/controls")
local demo = require("support/demo/frames")
local interaction = require("poker/ui/interaction")
local layout = require("poker/ui/layout")
local presenter = require("poker/ui/presenter")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local translator = require("support/demo/translator")

local SETTINGS = { t = translator.new("es"), coach = true }
local SCREEN = { width = 600, height = 800, dpi = 167 }

local function scene(frame_index)
    local frame = demo.frames()[frame_index]
    local model = presenter.table_model(frame.session, frame.state, SETTINGS, frame.turn)
    local l = layout.compute({ width = SCREEN.width, height = SCREEN.height, dpi = SCREEN.dpi,
        opponents = #model.seats })
    local state = interaction.new()
    return model, l, state, controls.build(l, model, state)
end

local function paint(frame_index, clip)
    local model, l, state, list = scene(frame_index)
    local canvas = svg_canvas.new(SCREEN.width, SCREEN.height)
    table_view.paint(canvas, l, model, state, list, clip)
    return canvas, l
end

describe("table painting", function()
    it("draws only the texts inside the dirty zone", function()
        local full, l = paint(2)
        local zone = table_view.zone_rect(l, "bottom")
        local partial = paint(2, zone)
        assert.is_true(#partial.texts > 0)
        assert.is_true(#partial.texts < #full.texts)
        for _, text in ipairs(partial.texts) do
            assert.is_true(text.baseline >= zone.y, text.text)
        end
    end)

    it("puts a suit on every face up card", function()
        local model = scene(4)
        local canvas = paint(4)
        assert.are.equal(#model.board + #model.hero.cards, #canvas.suits)
    end)
end)
