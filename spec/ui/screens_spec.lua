local boxes = require("support/boxes")
local gallery = require("support/gallery")
local translator = require("support/demo/translator")
local layout = require("poker/ui/layout")
local page_layout = require("poker/ui/page_layout")
local render = require("support/render")

local MAX_TEXT_SIZES = 3
local HOME_TEXT_SIZES = 4 -- the home mockup pairs a very large bankroll with a title, labels and body text
local TRANSLATORS = { es = translator.new("es") }

local function card_rank_sizes(l)
    local out = {}
    for _, metrics in pairs(l.cards) do out[metrics.rank] = true end
    for _, size in pairs(l.text) do out[size] = nil end
    return out
end

local function distinct_sizes(rendered)
    local ranks, seen, count = card_rank_sizes(rendered.layout), {}, 0
    for _, text in ipairs(rendered.canvas.texts) do
        if not ranks[text.size] and not seen[text.size] then
            seen[text.size], count = true, count + 1
        end
    end
    return count
end

local function check_texts(rendered, screen, label)
    for _, text in ipairs(rendered.canvas.texts) do
        assert.is_false(text.overflow, label .. " overflows with " .. text.text)
        local within = text.x >= 0 and text.x + text.width <= screen.width
        assert.is_true(within, label .. " leaves the screen with " .. text.text)
    end
end

local function check_controls(rendered, screen, label)
    local tappable, bounds = page_layout.tappable(rendered.arranged), boxes.screen(screen.width, screen.height)
    for index, control in ipairs(tappable) do
        local tall_enough = control.rect.h >= rendered.layout.touch_min
        assert.is_true(tall_enough, label .. " control too short " .. tostring(control.id))
        assert.is_true(boxes.inside(control.rect, bounds), label .. " control off screen " .. tostring(control.id))
        for other = index + 1, #tappable do
            assert.is_false(boxes.overlaps(control.rect, tappable[other].rect), label .. " controls overlap")
        end
    end
end

local function check_items(rendered, screen, label)
    local items, bounds = rendered.arranged.items, boxes.screen(screen.width, screen.height)
    for index, entry in ipairs(items) do
        assert.is_true(boxes.inside(entry.rect, bounds), label .. " block off screen " .. entry.block.kind)
        for other = index + 1, #items do
            local message = label .. " blocks overlap " .. entry.block.kind
            assert.is_false(boxes.overlaps(entry.rect, items[other].rect), message)
        end
    end
end

local function check_entry(entry, screen, t)
    for _, rendered in ipairs(render.all_pages(entry, t, screen)) do
        local label = entry.name .. "@" .. screen.name .. " p" .. rendered.index
        check_texts(rendered, screen, label)
        check_controls(rendered, screen, label)
        check_items(rendered, screen, label)
        local allowed = entry.screen == "home" and HOME_TEXT_SIZES or MAX_TEXT_SIZES
        assert.is_true(distinct_sizes(rendered) <= allowed, label .. " uses more type sizes than allowed")
    end
end

describe("every new screen", function()
    for lang, t in pairs(TRANSLATORS) do
        for _, screen in ipairs(render.SCREENS) do
            it("fits " .. screen.width .. "x" .. screen.height .. " in " .. lang, function()
                for _, entry in ipairs(gallery.scenes()) do check_entry(entry, screen, t) end
            end)
        end
    end

    it("fits every character card and every venue sheet, whatever the text length", function()
        local t = TRANSLATORS.es
        for _, screen in ipairs(render.SCREENS) do
            for _, entry in ipairs(gallery.every_character()) do check_entry(entry, screen, t) end
            for _, entry in ipairs(gallery.every_venue()) do check_entry(entry, screen, t) end
        end
    end)

    it("covers the shared primitives page, with every tab and row a tap target", function()
        local t, found = TRANSLATORS.es, {}
        for _, entry in ipairs(gallery.scenes()) do
            if entry.name == "primitives" then found = entry end
        end
        assert.are.equal("primitives", found.name)
        for _, screen in ipairs(render.SCREENS) do
            local controls = 0
            for _, rendered in ipairs(render.all_pages(found, t, screen)) do
                for _, control in ipairs(page_layout.tappable(rendered.arranged)) do
                    controls = controls + 1
                    local touch = rendered.layout.touch_min
                    assert.is_true(control.rect.h >= touch and control.rect.w >= touch)
                end
            end
            assert.is_true(controls >= 10, screen.name)
        end
    end)

    it("keeps the touch target at 9 mm on the reference Kindle", function()
        local l = page_layout.compute({ width = 600, height = 800, dpi = 167 })
        assert.are.equal(layout.min_touch_px(167), l.touch_min)
        assert.is_true(l.header_h >= l.touch_min and l.pager_h >= l.touch_min and l.footer_h >= l.touch_min)
    end)
end)
