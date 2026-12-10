local blocks = require("poker/ui/draw/blocks")
local input = require("poker/ui/draw/blocks/input")
local layout = require("poker/ui/layout")
local metrics = require("poker/ui/draw/metrics")
local util = require("poker/core/util")

local page_layout = {}

local REF_HEIGHT = 800
local MARGIN = 28
local TEXT_SIZES = { xl = 60, l = 30, m = 22, s = 17 }
local HEADER_HEIGHT = 64
local BACK_WIDTH = 160
local PAGER_HEIGHT = 68
local FOOTER_HEIGHT = 72
local TOP_PAD = 28
local BOTTOM_PAD = 14
local FOOTER_GAP = 12
local PAGER_ZONES = 3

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

local function prepared(canvas, l, item)
    if item.prep == nil and item.handler.height then
        local _, prep = item.handler.measure(canvas, l, item.block, l.content_width)
        item.prep = prep
    end
    return item.prep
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

local function stacked_height(items, from)
    local total = 0
    for index = from, #items do total = total + items[index].h + items[index].before end
    return total
end

local function start_page(pages, current)
    local last = current[#current]
    local carried = #current > 1 and last.block.keep_next and table.remove(current)
    pages[#pages + 1] = current
    return carried and { carried } or {}
end

local function paginate(items, available)
    local pages, current, used = {}, {}, 0
    for _, item in ipairs(items) do
        local need = item.h + (#current > 0 and item.before or 0)
        if #current > 0 and used + need > available then
            current = start_page(pages, current)
            used = current[1] and current[1].h or 0
            need = item.h + (#current > 0 and item.before or 0)
        end
        current[#current + 1] = item
        used = used + need
    end
    pages[#pages + 1] = current
    return pages
end

local function zones(l, page, paged, dock_h)
    local top = page.back and l.header_h or l.px(TOP_PAD)
    local bottom = l.height - l.px(BOTTOM_PAD)
    local footer, dock, pager
    if page.footer then
        footer = { x = l.left, y = bottom - l.footer_h, w = l.content_width, h = l.footer_h }
        bottom = footer.y - l.px(FOOTER_GAP)
    end
    if dock_h > 0 then
        dock = { x = l.left, y = bottom - dock_h, w = l.content_width, h = dock_h }
        bottom = dock.y
    end
    if paged then
        pager = { x = l.left, y = bottom - l.pager_h, w = l.content_width, h = l.pager_h }
        bottom = pager.y
    end
    return { body = { x = l.left, y = top, w = l.content_width, h = bottom - top }, footer = footer, pager = pager,
        dock = dock }
end

local function split_pages(l, items, page, dock_h)
    local plain = zones(l, page, false, dock_h)
    local pages = paginate(items, plain.body.h)
    if #pages == 1 then return pages, plain end
    local paged = zones(l, page, true, dock_h)
    return paginate(items, paged.body.h), paged
end

local function place(canvas, l, items, body, anchor)
    local placed, y, anchored = {}, body.y, false
    for index, item in ipairs(items) do
        if index > 1 then y = y + item.before end
        if anchor and item.block.bottom and not anchored then
            anchored = true
            y = math.max(y, body.y + body.h - stacked_height(items, index) + item.before)
        end
        placed[index] = { block = item.block, handler = item.handler, prep = prepared(canvas, l, item),
            rect = { x = body.x, y = y, w = body.w, h = item.h } }
        y = y + item.h
    end
    return placed
end

local function pager_controls(rect, index, count)
    local third = math.floor(rect.w / PAGER_ZONES)
    return {
        id = "page_prev", rect = { x = rect.x, y = rect.y, w = third, h = rect.h },
        disabled = index <= metrics.FIRST_PAGE,
    }, {
        id = "page_next", rect = { x = rect.x + rect.w - third, y = rect.y, w = third, h = rect.h },
        disabled = index >= count,
    }
end

local function collect_controls(l, placed, extra)
    local out = {}
    for _, entry in ipairs(placed) do
        local handler = entry.handler
        for _, control in ipairs(handler.controls and handler.controls(l, entry.block, entry.rect) or {}) do
            out[#out + 1] = control
        end
    end
    for _, control in ipairs(extra) do out[#out + 1] = control end
    return out
end

local function back_control(l, page)
    local label = type(page.back) == "string" and page.back or nil
    local rect = { x = l.left - l.px(metrics.BACK_OVERHANG), y = 0, w = l.px(BACK_WIDTH), h = l.header_h }
    if page.header then rect.x = l.left + l.content_width - rect.w + l.px(metrics.BACK_OVERHANG) end
    return { id = "back", go = { back = true }, label = label, rect = rect }
end

local function chrome_of(l, page, zone, labels, index, count)
    local chrome, extra = { labels = labels }, {}
    if page.back then
        chrome.back = back_control(l, page)
        chrome.title = page.header and page.header.title
        extra[#extra + 1] = chrome.back
    end
    if zone.pager then
        chrome.pager = zone.pager
        chrome.prev, chrome.next = pager_controls(zone.pager, index, count)
        extra[#extra + 1], extra[#extra + 2] = chrome.prev, chrome.next
    end
    if zone.footer then
        chrome.footer = input.row_controls(l, page.footer, zone.footer)
        for _, control in ipairs(chrome.footer) do extra[#extra + 1] = control end
    end
    return chrome, extra
end

function page_layout.arrange(canvas, l, page, index, labels)
    local measure = measurements(canvas, l, page)
    local pages, zone = split_pages(l, measure.items, page, measure.dock_h)
    local current = util.clamp(index or metrics.FIRST_PAGE, metrics.FIRST_PAGE, math.max(#pages, 1))
    local placed = place(canvas, l, pages[current], zone.body, #pages == 1)
    if zone.dock then placed[#placed + 1] = { block = page.dock, handler = dock_handler(page), rect = zone.dock } end
    local chrome, extra = chrome_of(l, page, zone, labels, current, #pages)
    return { items = placed, controls = collect_controls(l, placed, extra), pages = #pages, index = current,
        chrome = chrome }
end

function page_layout.tappable(arranged)
    local out = {}
    for _, control in ipairs(arranged.controls) do
        if not control.disabled then out[#out + 1] = control end
    end
    return out
end

return page_layout
