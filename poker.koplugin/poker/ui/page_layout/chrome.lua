local input = require("poker/ui/draw/blocks/input")
local metrics = require("poker/ui/draw/metrics")

local chrome = {}

local BACK_WIDTH = 160
local PAGER_ZONES = 3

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

function chrome.collect(l, placed, extra)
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

function chrome.of(l, page, zone, labels, index, count)
    local result, extra = { labels = labels }, {}
    if page.back then
        result.back = back_control(l, page)
        result.title = page.header and page.header.title
        extra[#extra + 1] = result.back
    end
    if zone.pager then
        result.pager = zone.pager
        result.prev, result.next = pager_controls(zone.pager, index, count)
        extra[#extra + 1], extra[#extra + 2] = result.prev, result.next
    end
    if zone.footer then
        result.footer = input.row_controls(l, page.footer, zone.footer)
        for _, control in ipairs(result.footer) do extra[#extra + 1] = control end
    end
    return result, extra
end

return chrome
