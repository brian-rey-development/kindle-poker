local blocks = require("poker/ui/draw/blocks")
local gallery = require("support/gallery")
local page_layout = require("poker/ui/page_layout")
local render = require("support/render")
local svg_canvas = require("support/svg_canvas")
local ui_env = require("support/ui_env")

local LANGUAGES = { "es", "en" }
local LONG_LIST = 120
local ROW_DOZEN = 12

local function layout_of(screen)
    return page_layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi })
end

for _, lang in ipairs(LANGUAGES) do
    describe("the heights that decide the pages in " .. lang, function()
        local env

        setup(function() env = ui_env.for_language(lang) end)
        teardown(ui_env.reset)

        it("equal the measured height of every row of every scene, so the pages stay as they were", function()
            local checked = 0
            for _, screen in ipairs(render.SCREENS) do
                local l = layout_of(screen)
                local canvas = svg_canvas.new(screen.width, screen.height)
                for _, entry in ipairs(gallery.scenes(env.source)) do
                    for _, block in ipairs(gallery.page_of(entry, env.t).blocks) do
                        local handler = blocks[block.kind]
                        if handler.height then
                            local measured = handler.measure(canvas, l, block, l.content_width)
                            assert.are.equal(measured, handler.height(canvas, l, block, l.content_width),
                                entry.name .. " " .. tostring(block.title))
                            checked = checked + 1
                        end
                    end
                end
            end
            assert.is_true(checked > 100, checked)
        end)
    end)
end

describe("a long list", function()
    local screen = render.SCREENS[1]
    local l = layout_of(screen)

    local function history_page()
        local rows = {}
        for index = 1, LONG_LIST do
            rows[index] = { kind = "chevron_row", title = "Mano " .. index, subtitle = "Club Central, " .. index,
                value = "+USD " .. index, go = { to = "hand", args = { id = index } } }
        end
        return { id = "history", back = true, blocks = rows }
    end

    it("gets its lines for the rows of the page on show only", function()
        local handler, prepared = blocks.chevron_row, 0
        local measure = handler.measure
        handler.measure = function(...) prepared = prepared + 1; return measure(...) end
        local canvas = svg_canvas.new(screen.width, screen.height)
        local arranged = page_layout.arrange(canvas, l, history_page(), 1, {})
        handler.measure = measure
        assert.is_true(arranged.pages > 1)
        assert.are.equal(#arranged.items, prepared)
        assert.is_true(prepared < ROW_DOZEN, prepared)
    end)

    it("keeps its page count when a later page is shown", function()
        local page, canvas = history_page(), svg_canvas.new(screen.width, screen.height)
        local first = page_layout.arrange(canvas, l, page, 1, {})
        local later = page_layout.arrange(canvas, l, page, 3, {})
        assert.are.equal(first.pages, later.pages)
        assert.are.equal(3, later.index)
    end)
end)
