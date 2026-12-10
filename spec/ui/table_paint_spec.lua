local controls = require("poker/ui/controls")
local demo = require("support/demo/frames")
local interaction = require("poker/ui/interaction")
local table_layout = require("poker/ui/table_layout")
local presenter = require("poker/ui/presenter")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local translator = require("support/demo/translator")
local typeset = require("poker/ui/draw/typeset")

local SETTINGS = { t = translator.new("es"), coach = true }
local SCREEN = { width = 600, height = 800, dpi = 167 }
-- The white edge a filled button puts around its icon.
local ICON_FRAME = 3

local function scene(frame_index)
    local frame = demo.frames()[frame_index]
    local model = presenter.table_model(frame.session, frame.state, SETTINGS, frame.turn)
    local l = table_layout.compute({ width = SCREEN.width, height = SCREEN.height, dpi = SCREEN.dpi,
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

    it("draws an icon on every button the player can press, and none on a disabled one", function()
        for index = 1, #demo.frames() do
            local model = scene(index)
            local canvas = paint(index)
            local expected = {}
            for _, button in ipairs(model.actions) do
                if not button.disabled and canvas:has_image("action", button.id) then
                    expected[#expected + 1] = button.id
                end
            end
            local drawn = {}
            for _, image in ipairs(canvas.images.action) do drawn[#drawn + 1] = image.id end
            assert.are.same(expected, drawn)
        end
        assert.are.equal(3, #paint(1).images.action)
    end)

    it("keeps the icon of a two line button clear of the amount under it", function()
        local canvas, l = paint(1)
        local amount
        for _, button in ipairs(scene(1).actions) do
            if button.id == "call" then amount = button.detail end
        end
        local icon, below
        for _, image in ipairs(canvas.images.action) do
            if image.id == "call" then icon = image.box end
        end
        for _, text in ipairs(canvas.texts) do
            if text.text == amount and text.baseline > icon.y then below = text end
        end
        local framed_bottom = icon.y + icon.h + l.px(ICON_FRAME)
        assert.is_true(framed_bottom <= below.baseline - typeset.cap(below.size))
    end)

    it("puts a suit on every face up card", function()
        local model = scene(4)
        local canvas = paint(4)
        assert.are.equal(#model.board + #model.hero.cards, #canvas.suits)
    end)
end)

describe("the device canvas", function()
    local NAMES = { "ffi/blitbuffer", "device", "ui/font", "ui/widget/textwidget", "ui/renderimage",
        "poker/ui/draw/ko_canvas", "poker/ui/draw/portraits", "poker/ui/draw/illustrations", "poker/ui/draw/suits" }
    local BOX = { x = 0, y = 0, w = 40, h = 40 }
    local saved, log, ko_canvas, bb

    local function fake_image()
        return { getWidth = function() return 8 end, getHeight = function() return 8 end,
            free = function() log.freed = log.freed + 1 end }
    end

    local function install(decoded)
        local text_widget = { getWidth = function() return 1 end, getBaseline = function() return 1 end,
            free = function() end, paintTo = function() log.letters = log.letters + 1 end }
        local stubs = {
            ["ffi/blitbuffer"] = { Color8 = function(ink) return ink end },
            ["device"] = { screen = { scaleBySize = function(_, size) return size end } },
            ["ui/font"] = { getFace = function() return {} end },
            ["ui/widget/textwidget"] = { new = function() return text_widget end },
            ["ui/renderimage"] = {
                renderImageFile = function() return decoded and fake_image() or nil end,
                renderSVGImageFile = function() return decoded and fake_image() or nil end,
            },
        }
        for name, stub in pairs(stubs) do package.loaded[name] = stub end
        for _, name in ipairs({ "ko_canvas", "portraits", "illustrations", "suits" }) do
            package.loaded["poker/ui/draw/" .. name] = nil
        end
        ko_canvas = require("poker/ui/draw/ko_canvas")
    end

    before_each(function()
        saved = {}
        for _, name in ipairs(NAMES) do saved[name] = package.loaded[name] end
        log = { freed = 0, letters = 0, alpha = 0, plain = 0 }
        bb = { alphablitFrom = function() log.alpha = log.alpha + 1 end,
            blitFrom = function() log.plain = log.plain + 1 end, paintRect = function() end }
    end)

    after_each(function()
        for _, name in ipairs(NAMES) do package.loaded[name] = saved[name] end
    end)

    it("blits suits with alpha and every other picture without", function()
        install(true)
        local canvas = ko_canvas.new(bb)
        canvas:suit(2, 0, 0, 20)
        assert.is_true(canvas:image("portrait", "ch_001", BOX))
        assert.is_true(canvas:image("illustration", "home_game", BOX))
        assert.are.same({ 1, 2 }, { log.alpha, log.plain })
    end)

    it("frees the suit, portrait and venue images when the cache is cleared", function()
        install(true)
        local canvas = ko_canvas.new(bb)
        canvas:suit(2, 0, 0, 20)
        canvas:image("portrait", "ch_001", BOX)
        canvas:image("illustration", "home_game", BOX)
        ko_canvas.clear_cache()
        assert.are.equal(3, log.freed)
    end)

    it("knows which pictures exist and draws a letter for a suit it cannot decode", function()
        install(false)
        local canvas = ko_canvas.new(bb)
        assert.is_true(canvas:has_image("portrait", "ch_001"))
        assert.is_false(canvas:has_image("portrait", "ch_999"))
        assert.is_true(canvas:has_image("illustration", "home_game"))
        assert.is_false(canvas:has_image("illustration", "no_such_venue"))
        canvas:suit(3, 0, 0, 20)
        assert.are.same({ 0, 1 }, { log.alpha, log.letters })
    end)
end)
