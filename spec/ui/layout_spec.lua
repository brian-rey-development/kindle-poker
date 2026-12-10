local boxes = require("support/boxes")
local layout = require("poker/ui/layout")
local table_layout = require("poker/ui/table_layout")

local SCREENS = {
    { name = "Kindle Basic 3", width = 600, height = 800, dpi = 167 },
    { name = "Paperwhite 1072x1448", width = 1072, height = 1448, dpi = 300 },
}

local function span(row)
    local first, last = row[1], row[#row]
    return { x = first.x, y = first.y, w = last.x + last.w - first.x, h = first.h }
end

local function zones_of(l)
    local out = { { "header", l.header }, { "pot", l.pot }, { "hero", l.hero.rect }, { "zone", l.zone },
        { "board", span(l.board) } }
    for index, seat in ipairs(l.seats) do
        out[#out + 1] = { "seat" .. index, seat }
    end
    return out
end

local function compute(screen, opponents)
    return table_layout.compute({
        width = screen.width, height = screen.height, dpi = screen.dpi, opponents = opponents,
    })
end

describe("layout", function()
    for _, screen in ipairs(SCREENS) do
        for opponents = 1, 5 do
            it(screen.name .. " with " .. opponents .. " opponents has no overlaps and stays on screen", function()
                local l = compute(screen, opponents)
                local zones, bounds = zones_of(l), boxes.screen(l.width, l.height)
                for index, entry in ipairs(zones) do
                    assert.is_true(boxes.inside(entry[2], bounds), entry[1] .. " leaves the screen")
                    for other = index + 1, #zones do
                        local name, box = zones[other][1], zones[other][2]
                        assert.is_false(boxes.overlaps(entry[2], box), entry[1] .. " overlaps " .. name)
                    end
                end
            end)
        end

        it(screen.name .. " keeps every action button at least 9 mm tall", function()
            local l = compute(screen, 5)
            assert.is_true(l.bar.h >= l.touch_min)
            assert.is_true(l.sizing_quick.h >= l.touch_min)
            assert.is_true(l.sizing_controls.h >= l.touch_min)
        end)

        it(screen.name .. " fits the sizing bar inside the bottom zone without touching the hero", function()
            local l = compute(screen, 5)
            assert.is_false(boxes.overlaps(l.sizing_quick, l.sizing_controls))
            assert.is_true(l.sizing_controls.y + l.sizing_controls.h <= l.zone.y + l.zone.h)
            assert.is_true(l.sizing_quick.y >= l.zone.y)
            assert.is_true(l.hero.rect.y + l.hero.rect.h <= l.zone.y)
        end)

        it(screen.name .. " keeps the hero cards beside the hero info", function()
            local l = compute(screen, 2)
            local last = l.hero.cards[2]
            assert.is_true(last.x + last.w < l.hero.info.x)
            assert.is_true(l.hero.info.x + l.hero.info.w <= l.width)
        end)
    end

    it("computes 9 mm as 60 px at 167 ppi and 107 px at 300 ppi", function()
        assert.are.equal(60, layout.min_touch_px(167))
        assert.are.equal(107, layout.min_touch_px(300))
    end)

    it("splits a row by weights with gaps and no leftover pixels", function()
        local cells = layout.row({ x = 10, y = 0, w = 568, h = 72 }, { 1, 1.4, 1 }, 12)
        assert.are.equal(3, #cells)
        assert.are.equal(10, cells[1].x)
        assert.are.equal(578, cells[3].x + cells[3].w)
        assert.is_true(cells[2].w > cells[1].w)
    end)

    it("gives equal weights to as many cells as asked", function()
        assert.are.same({ 1, 1, 1 }, layout.even(3))
        assert.are.same({}, layout.even(0))
    end)

    it("centers the 600 unit frame on a wider screen and keeps the margin on both sides", function()
        local frame = layout.frame(1072, 1448, 800, 28)
        assert.are.equal(1072 / 600, frame.scale)
        assert.are.equal(frame.left, 1072 - frame.left - frame.width)
        assert.are.equal(frame.px(28), frame.left - frame.origin)
    end)

    it("rejects an opponent count the table cannot seat", function()
        assert.has_error(function() compute(SCREENS[1], 6) end)
    end)
end)
