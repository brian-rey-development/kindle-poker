local blocks = require("poker/ui/draw/blocks")
local chrome = require("poker/ui/page_layout/chrome")
local layout = require("poker/ui/layout")
local metrics = require("poker/ui/draw/metrics")
local pagination = require("poker/ui/page_layout/pagination")
local util = require("poker/core/util")

local page_layout = {}

local REF_HEIGHT = 800
local MARGIN = 28
local TEXT_SIZES = { xl = 60, l = 30, m = 22, s = 17 }
local HEADER_HEIGHT = 64
local PAGER_HEIGHT = 68
local FOOTER_HEIGHT = 72

function page_layout.compute(options)
    local frame = layout.frame(options.width, options.height, REF_HEIGHT, MARGIN)
    local px, touch = frame.px, layout.min_touch_px(options.dpi)
    return {
        width = options.width, height = options.height, scale = frame.scale, left = frame.left,
        content_width = frame.width, touch_min = touch, text = layout.text_metrics(TEXT_SIZES, frame.scale),
        cards = layout.card_metrics(frame.scale), gap = px(metrics.BUTTON_GAP), px = px,
        header_h = math.max(px(HEADER_HEIGHT), touch), pager_h = math.max(px(PAGER_HEIGHT), touch),
        footer_h = math.max(px(FOOTER_HEIGHT), touch),
    }
end

-- Pagination needs every height. A block with a height function gives it without the lines that only a
-- visible block needs, and those are made when the block is placed.
local function measure_item(canvas, l, block)
    local handler = assert(blocks[block.kind], "unknown block " .. tostring(block.kind))
    local item = { block = block, handler = handler, before = l.px(block.before or 0) }
    if handler.height then
        item.h = handler.height(canvas, l, block, l.content_width)
    else
        item.h, item.prep = handler.measure(canvas, l, block, l.content_width)
    end
    return item
end

local function measure_all(canvas, l, page)
    local items = {}
    for index, block in ipairs(page.blocks) do items[index] = measure_item(canvas, l, block) end
    return items
end

-- Measuring wraps every text of the page, and turning a page or repainting changes none of it. A page
-- model is rebuilt whenever its data or state changes, so the model itself is the cache key.
local measured = setmetatable({}, { __mode = "k" })

local function dock_handler(page)
    return blocks[page.dock.kind]
end

local function measurements(canvas, l, page)
    local cached = measured[page]
    if cached and cached.layout == l then return cached end
    cached = {
        layout = l, items = measure_all(canvas, l, page),
        dock_h = page.dock and dock_handler(page).measure(canvas, l, page.dock, l.content_width) or 0,
    }
    measured[page] = cached
    return cached
end

function page_layout.arrange(canvas, l, page, index, labels)
    local measure = measurements(canvas, l, page)
    local pages, zone = pagination.split(l, measure.items, page, measure.dock_h)
    local current = util.clamp(index or metrics.FIRST_PAGE, metrics.FIRST_PAGE, math.max(#pages, 1))
    local placed = pagination.place(canvas, l, pages[current], zone.body, #pages == 1)
    if zone.dock then placed[#placed + 1] = { block = page.dock, handler = dock_handler(page), rect = zone.dock } end
    local chrome_parts, extra = chrome.of(l, page, zone, labels, current, #pages)
    return { items = placed, controls = chrome.collect(l, placed, extra), pages = #pages, index = current,
        chrome = chrome_parts }
end

function page_layout.tappable(arranged)
    local out = {}
    for _, control in ipairs(arranged.controls) do
        if not control.disabled then out[#out + 1] = control end
    end
    return out
end

return page_layout
