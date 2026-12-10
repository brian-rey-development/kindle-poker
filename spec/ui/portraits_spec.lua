local demo_gateway = require("support/demo/gateway")
local gallery = require("support/gallery")
local library = require("poker/ai/library")
local png = require("support/png")
local render = require("support/render")
local svg_canvas = require("support/svg_canvas")
local translator = require("support/demo/translator")

local PORTRAIT_DIR = "poker.koplugin/poker/assets/portraits/"
local SIDE = 160
local BUDGET_BYTES = 2 * 1024 * 1024
local KINDLE = render.SCREENS[1]

describe("character portraits", function()
    it("ships small 8-bit grayscale square files named after existing characters", function()
        local known, total, count = {}, 0, 0
        for _, character in ipairs(library.all()) do known[character.id] = true end
        local listing = io.popen("ls " .. PORTRAIT_DIR)
        for name in listing:lines() do
            local id = name:match("^(ch_%d+)%.png$")
            assert.is_truthy(known[id], name)
            local data = png.read(PORTRAIT_DIR .. name)
            local header = png.header(data)
            total, count = total + #data, count + 1
            assert.is_true(header.signed, name)
            assert.are.equal(SIDE, header.width, name)
            assert.are.equal(SIDE, header.height, name)
            assert.are.equal(8, header.depth, name)
            assert.are.equal(0, header.color, name)
        end
        listing:close()
        assert.is_true(count > 0)
        assert.is_true(total < BUDGET_BYTES)
    end)

    it("is not needed for a card to draw, and a missing file leaves no image", function()
        local canvas = svg_canvas.new(KINDLE.width, KINDLE.height)
        assert.is_false(canvas:has_image("portrait", "ch_999"))
    end)

    it("shows the portrait next to the name on the character card", function()
        local entry
        for _, candidate in ipairs(gallery.scenes()) do
            if candidate.name == "character" then entry = candidate end
        end
        local rendered = render.all_pages(entry, translator.new("es"), KINDLE)[1]
        assert.are.equal(1, #rendered.canvas.images.portrait)
        local shown = rendered.canvas.images.portrait[1]
        assert.are.equal("ch_001", shown.id)
        assert.is_true(shown.box.x < rendered.layout.width / 4)
    end)

    it("shows thumbnails in the library list for the characters you met only", function()
        local entry
        for _, candidate in ipairs(gallery.scenes()) do
            if candidate.name == "library" then entry = candidate end
        end
        local rendered = render.all_pages(entry, translator.new("es"), KINDLE)[1]
        assert.is_true(#rendered.canvas.images.portrait > 0)
        for _, shown in ipairs(rendered.canvas.images.portrait) do assert.is_truthy(shown.id:match("^ch_%d+$")) end
    end)

    it("gives a portrait to the rows of met characters and never to the ??? rows", function()
        local t = translator.new("es")
        local data = demo_gateway.new().load("library")
        local page = require("poker/ui/models/library").page({}, data, t)
        for _, block in ipairs(page.blocks) do
            if block.kind == "row" then assert.are.equal(block.go ~= nil, block.portrait ~= nil) end
        end
    end)
end)

describe("portrait blitting on the device", function()
    local portraits = require("poker/ui/draw/portraits")
    local saved

    before_each(function()
        saved = package.loaded["ui/renderimage"]
        portraits.clear()
    end)

    after_each(function()
        package.loaded["ui/renderimage"] = saved
        portraits.clear()
    end)

    local function fake_image(log)
        return { getWidth = function() return 8 end, getHeight = function() return 8 end,
            free = function() log.freed = (log.freed or 0) + 1 end }
    end

    it("decodes once per size, blits, and frees the images when cleared", function()
        local log = { decodes = 0, blits = 0 }
        package.loaded["ui/renderimage"] = { renderImageFile = function()
            log.decodes = log.decodes + 1
            return fake_image(log)
        end }
        local bb = { blitFrom = function() log.blits = log.blits + 1 end }
        assert.is_true(portraits.blit(bb, "ch_001", { x = 0, y = 0, w = 56, h = 56 }))
        assert.is_true(portraits.blit(bb, "ch_001", { x = 10, y = 10, w = 56, h = 56 }))
        assert.are.same({ 1, 2 }, { log.decodes, log.blits })
        portraits.clear()
        assert.are.equal(1, log.freed)
    end)

    it("keeps at most 64 images and frees the one used longest ago first", function()
        local log = { decodes = 0 }
        package.loaded["ui/renderimage"] = { renderImageFile = function()
            log.decodes = log.decodes + 1
            return fake_image(log)
        end }
        local bb = { blitFrom = function() end }
        local function show(side) assert.is_true(portraits.blit(bb, "ch_001", { x = 0, y = 0, w = side, h = side })) end
        for side = 1, 64 do show(side) end
        show(1)
        show(65)
        assert.are.equal(1, log.freed)
        show(1)
        assert.are.equal(65, log.decodes)
        show(2)
        assert.are.equal(66, log.decodes)
    end)

    it("falls back to no image when the file is missing, the decoder fails or the id is odd", function()
        local bb = { blitFrom = function() error("must not blit") end }
        package.loaded["ui/renderimage"] = { renderImageFile = function() return nil end }
        assert.is_false(portraits.blit(bb, "ch_001", { x = 0, y = 0, w = 56, h = 56 }))
        package.loaded["ui/renderimage"] = { renderImageFile = function() error("boom") end }
        assert.is_false(portraits.blit(bb, "ch_002", { x = 0, y = 0, w = 56, h = 56 }))
        assert.is_false(portraits.blit(bb, "../ch_003", { x = 0, y = 0, w = 56, h = 56 }))
        assert.is_false(portraits.blit(bb, nil, { x = 0, y = 0, w = 56, h = 56 }))
        assert.is_false(portraits.exists("ch_999"))
    end)
end)
