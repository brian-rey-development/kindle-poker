local demo_career = require("support/demo/career")
local demo_gateway = require("support/demo/gateway")
local gallery = require("support/gallery")
local render = require("support/render")
local svg_canvas = require("support/svg_canvas")
local translator = require("support/demo/translator")
local venue_model = require("poker/ui/models/venue")

local VENUE_DIR = "poker.koplugin/poker/assets/venues/"
local PNG_SIGNATURE = "\137PNG\r\n\26\n"
local WIDTH = 544
local BUDGET_BYTES = 60 * 1024
local KINDLE = render.SCREENS[1]

local function read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local data = file:read("*a")
    file:close()
    return data
end

local function big_endian(bytes)
    local value = 0
    for _, byte in ipairs(bytes) do value = value * 256 + byte end
    return value
end

local function page_of(venue_id)
    local data = demo_gateway.new().load("venue", { venue_id = venue_id })
    return venue_model.page(venue_model.initial({}, data), data, translator.new("es"))
end

local function picture_of(page)
    for _, block in ipairs(page.blocks) do
        if block.kind == "picture" then return block end
    end
    return nil
end

describe("venue illustrations", function()
    it("ships a small 8-bit grayscale file of the same width for every venue", function()
        for _, venue in ipairs(demo_career.venues()) do
            local png = read(VENUE_DIR .. venue.id .. ".png")
            assert.is_truthy(png, venue.id)
            assert.are.equal(PNG_SIGNATURE, png:sub(1, 8))
            assert.are.equal(WIDTH, big_endian({ png:byte(17, 20) }), venue.id)
            assert.are.equal(8, png:byte(25), venue.id)
            assert.are.equal(0, png:byte(26), venue.id)
            assert.is_true(#png < BUDGET_BYTES, venue.id)
        end
    end)

    it("puts the picture of the venue under the title on every venue sheet", function()
        for _, venue in ipairs(demo_career.venues()) do
            local page = page_of(venue.id)
            assert.are.equal("heading", page.blocks[1].kind)
            assert.are.same({ kind = "picture", illustration = venue.id }, page.blocks[2])
        end
    end)

    it("draws the picture full width and keeps the buy-in and the button on the first page", function()
        for _, name in ipairs({ "venue_westbury", "venue_home_game", "venue_central_club" }) do
            local entry
            for _, candidate in ipairs(gallery.scenes()) do
                if candidate.name == name then entry = candidate end
            end
            local first = render.all_pages(entry, translator.new("es"), KINDLE)[1]
            assert.are.equal(1, #first.canvas.illustrations, name)
            assert.are.equal(first.layout.content_width, first.canvas.illustrations[1].box.w, name)
            local ids = {}
            for _, control in ipairs(first.arranged.controls) do ids[control.id or "?"] = true end
            assert.is_true(ids.sit and ids.buyin_down, name)
        end
    end)

    it("draws nothing and takes no room when the file is missing", function()
        local canvas = svg_canvas.new(KINDLE.width, KINDLE.height)
        assert.is_false(canvas:has_illustration("no_such_venue"))
        local blocks = require("poker/ui/draw/blocks")
        local l = require("poker/ui/page_layout").compute({ width = KINDLE.width, height = KINDLE.height,
            dpi = KINDLE.dpi })
        local height = blocks.picture.measure(canvas, l, { kind = "picture", illustration = "no_such_venue" },
            l.content_width)
        assert.are.equal(0, height)
        assert.is_truthy(picture_of(page_of("home_game")))
    end)
end)

describe("illustrations on the device", function()
    local illustrations = require("poker/ui/draw/illustrations")
    local saved

    before_each(function()
        saved = package.loaded["ui/renderimage"]
        illustrations.clear()
    end)

    after_each(function()
        package.loaded["ui/renderimage"] = saved
        illustrations.clear()
    end)

    it("decodes once per size, blits and frees, and falls back to nothing on a bad file or id", function()
        local log = { decodes = 0, blits = 0, freed = 0 }
        local image = { getWidth = function() return 8 end, getHeight = function() return 4 end,
            free = function() log.freed = log.freed + 1 end }
        package.loaded["ui/renderimage"] = { renderImageFile = function()
            log.decodes = log.decodes + 1
            return image
        end }
        local bb = { blitFrom = function() log.blits = log.blits + 1 end }
        local box = { x = 0, y = 0, w = 544, h = 163 }
        assert.is_true(illustrations.blit(bb, "home_game", box))
        assert.is_true(illustrations.blit(bb, "home_game", box))
        assert.are.same({ 1, 2 }, { log.decodes, log.blits })
        illustrations.clear()
        assert.are.equal(1, log.freed)
        assert.is_false(illustrations.blit(bb, "../home_game", box))
        package.loaded["ui/renderimage"] = { renderImageFile = function() error("boom") end }
        assert.is_false(illustrations.blit(bb, "westbury_arms", box))
        assert.is_false(illustrations.exists("no_such_venue"))
    end)
end)
