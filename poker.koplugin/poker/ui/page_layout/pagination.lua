local pagination = {}

local TOP_PAD = 28
local BOTTOM_PAD = 14
local FOOTER_GAP = 12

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

function pagination.split(l, items, page, dock_h)
    local plain = zones(l, page, false, dock_h)
    local pages = paginate(items, plain.body.h)
    if #pages == 1 then return pages, plain end
    local paged = zones(l, page, true, dock_h)
    return paginate(items, paged.body.h), paged
end

local function prepared(canvas, l, item)
    if item.prep == nil and item.handler.height then
        local _, prep = item.handler.measure(canvas, l, item.block, l.content_width)
        item.prep = prep
    end
    return item.prep
end

function pagination.place(canvas, l, items, body, anchor)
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

return pagination
