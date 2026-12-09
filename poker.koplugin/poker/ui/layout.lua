local layout = {}

local REF_WIDTH = 600
local MM_PER_INCH = 25.4
local MIN_TOUCH_MM = 9
local MAX_OPPONENTS = 5
local BOARD_SIZE = 5
local HERO_HAND_SIZE = 2

local MARGIN = 16
local SEAT = { w = 272, h = 84 }
local CARD_GAP = 8
local CARD_SIZES = {
    hero = { w = 88, h = 124, rank = 58, suit = 54, pad = 9, gap = 10 },
    board = { w = 76, h = 104, rank = 48, suit = 44, pad = 8, gap = CARD_GAP },
    mini = { w = 38, h = 52, rank = 22, suit = 20, pad = 4, gap = 4 },
}
local TEXT_SIZES = { l = 26, m = 20, s = 16 }
local BUTTON_ROW = 72
local SIZING_ROW = 64
local SIZING_GAP = 8
local STATUS_H = 64
local BOTTOM_PAD = 8
local MENU_W = 112
local BUTTON_GAP = 12
local CARD_BORDER = 2.5
local MIN_BORDER = 2
local CARD_RADIUS_RATIO = 0.1

local FLOW = {
    { "header", 48 }, { "gap_top", 8 }, { "row_a", SEAT.h }, { "gap_rows", 8 }, { "row_b", SEAT.h },
    { "gap_board", 10 }, { "board", CARD_SIZES.board.h }, { "gap_pot", 6 }, { "pot", 32 },
    { "gap_seat", 8 }, { "seat_b", SEAT.h }, { "gap_hero", 8 }, { "hero", 152 },
    { "bottom", STATUS_H + BUTTON_ROW + BOTTOM_PAD },
}
local SLACK_GAPS = { "gap_top", "gap_rows", "gap_board", "gap_pot", "gap_seat", "gap_hero" }
local REF_HEIGHT = 0
for _, entry in ipairs(FLOW) do REF_HEIGHT = REF_HEIGHT + entry[2] end

local SLOTS_BY_COUNT = {
    { "TC" },
    { "TL", "TR" },
    { "ML", "TC", "MR" },
    { "ML", "TL", "TR", "MR" },
    { "ML", "TL", "TR", "MR", "B" },
}

local function rect(x, y, w, h)
    return { x = x, y = y, w = w, h = h }
end

local function round(value)
    return math.floor(value + 0.5)
end

local function scaled(units, scale)
    return round(units * scale)
end

layout.scaled = scaled

function layout.min_touch_px(dpi)
    return math.ceil(MIN_TOUCH_MM * dpi / MM_PER_INCH)
end

function layout.scale_for(width, height)
    return math.min(width / REF_WIDTH, height / REF_HEIGHT)
end

function layout.contains(box, x, y)
    return x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h
end

function layout.row(box, weights, gap)
    local total, cells = 0, {}
    for _, weight in ipairs(weights) do total = total + weight end
    local room = box.w - gap * (#weights - 1)
    local x = box.x
    for index, weight in ipairs(weights) do
        local right = index == #weights and box.x + box.w or x + math.floor(room * weight / total)
        cells[index] = rect(x, box.y, right - x, box.h)
        x = right + gap
    end
    return cells
end

local function flow_heights(scale, height)
    local sizes, used = {}, 0
    for _, entry in ipairs(FLOW) do
        sizes[entry[1]] = scaled(entry[2], scale)
        used = used + sizes[entry[1]]
    end
    local slack = math.max(height - used, 0)
    local share = math.floor(slack / #SLACK_GAPS)
    for _, key in ipairs(SLACK_GAPS) do sizes[key] = sizes[key] + share end
    sizes.gap_hero = sizes.gap_hero + slack - share * #SLACK_GAPS
    return sizes
end

local function flow_positions(sizes)
    local ys, y = {}, 0
    for _, entry in ipairs(FLOW) do
        ys[entry[1]] = y
        y = y + sizes[entry[1]]
    end
    return ys
end

local function seat_slots(frame, ys, sizes)
    local w, h = scaled(SEAT.w, frame.scale), sizes.row_a
    local left, right = frame.left, frame.left + frame.width - w
    local center = frame.left + math.floor((frame.width - w) / 2)
    return {
        TL = rect(left, ys.row_a, w, h), TR = rect(right, ys.row_a, w, h), TC = rect(center, ys.row_a, w, h),
        ML = rect(left, ys.row_b, w, h), MR = rect(right, ys.row_b, w, h), B = rect(center, ys.seat_b, w, h),
    }
end

local function card_rects(frame, kind, count, y)
    local size = CARD_SIZES[kind]
    local w, h, gap = scaled(size.w, frame.scale), scaled(size.h, frame.scale), scaled(size.gap, frame.scale)
    local total = count * w + (count - 1) * gap
    local x = frame.left + math.floor((frame.width - total) / 2)
    local out = {}
    for index = 1, count do out[index] = rect(x + (index - 1) * (w + gap), y, w, h) end
    return out
end

local function hero_block(frame, ys, sizes)
    local box = rect(frame.origin, ys.hero, frame.screen_width - 2 * frame.origin, sizes.hero)
    local size = CARD_SIZES.hero
    local w, h, gap = scaled(size.w, frame.scale), scaled(size.h, frame.scale), scaled(size.gap, frame.scale)
    local y = box.y + math.floor((box.h - h) / 2)
    local cards = { rect(frame.left, y, w, h), rect(frame.left + w + gap, y, w, h) }
    local info_x = frame.left + HERO_HAND_SIZE * w + gap + scaled(MARGIN, frame.scale)
    local info = rect(info_x, y, frame.left + frame.width - info_x, h)
    return { rect = box, cards = cards, info = info }
end

local function bottom_block(frame, ys, sizes)
    local top, scale = ys.bottom, frame.scale
    local row_w, gap = frame.width, scaled(SIZING_GAP, scale)
    local sizing_h = scaled(SIZING_ROW, scale)
    local button_h = scaled(BUTTON_ROW, scale)
    return {
        status = rect(frame.left, top, row_w, scaled(STATUS_H, scale)),
        bar = rect(frame.left, top + scaled(STATUS_H, scale), row_w, button_h),
        sizing_quick = rect(frame.left, top, row_w, sizing_h),
        sizing_controls = rect(frame.left, top + sizing_h + gap, row_w, sizing_h),
        zone = rect(frame.left, top, row_w, sizes.bottom),
    }
end

local function card_metrics(scale)
    local out = {}
    for kind, size in pairs(CARD_SIZES) do
        out[kind] = {
            w = scaled(size.w, scale), h = scaled(size.h, scale), rank = scaled(size.rank, scale),
            suit = scaled(size.suit, scale), pad = scaled(size.pad, scale),
            border = math.max(MIN_BORDER, scaled(CARD_BORDER, scale)),
            radius = scaled(size.w * CARD_RADIUS_RATIO, scale),
        }
    end
    return out
end

layout.card_metrics = card_metrics

local function text_metrics(scale)
    local out = {}
    for name, size in pairs(TEXT_SIZES) do out[name] = scaled(size, scale) end
    return out
end

local function new_frame(width, height)
    local scale = layout.scale_for(width, height)
    local origin = math.floor((width - REF_WIDTH * scale) / 2)
    local margin = scaled(MARGIN, scale)
    return {
        scale = scale, screen_width = width, origin = origin,
        left = origin + margin, width = scaled(REF_WIDTH, scale) - 2 * margin,
    }
end

local function seat_rects(frame, ys, sizes, count)
    local slots = seat_slots(frame, ys, sizes)
    local seats = {}
    for index, slot in ipairs(SLOTS_BY_COUNT[count]) do seats[index] = slots[slot] end
    return seats
end

local function header_block(width, sizes, scale)
    local menu_w = scaled(MENU_W, scale)
    return rect(0, 0, width, sizes.header), rect(width - menu_w, 0, menu_w, sizes.header)
end

function layout.mini_cards(box, scale)
    local size = CARD_SIZES.mini
    local w, h, gap = scaled(size.w, scale), scaled(size.h, scale), scaled(size.gap, scale)
    local x = box.x + box.w - scaled(MARGIN, scale) - 2 * w - gap
    local y = box.y + math.floor((box.h - h) / 2)
    return { rect(x, y, w, h), rect(x + w + gap, y, w, h) }
end

function layout.compute(options)
    local count = options.opponents
    assert(count >= 1 and count <= MAX_OPPONENTS, "opponents must be 1..5")
    local frame = new_frame(options.width, options.height)
    local sizes = flow_heights(frame.scale, options.height)
    local ys = flow_positions(sizes)
    local bottom = bottom_block(frame, ys, sizes)
    local header, menu = header_block(options.width, sizes, frame.scale)
    return {
        width = options.width, height = options.height, scale = frame.scale,
        left = frame.left, content_width = frame.width, touch_min = layout.min_touch_px(options.dpi),
        header = header, menu = menu, seats = seat_rects(frame, ys, sizes, count),
        board = card_rects(frame, "board", BOARD_SIZE, ys.board),
        pot = rect(frame.left, ys.pot, frame.width, sizes.pot), hero = hero_block(frame, ys, sizes),
        status = bottom.status, bar = bottom.bar, zone = bottom.zone,
        sizing_quick = bottom.sizing_quick, sizing_controls = bottom.sizing_controls,
        gap = scaled(BUTTON_GAP, frame.scale), text = text_metrics(frame.scale), cards = card_metrics(frame.scale),
        px = function(units) return scaled(units, frame.scale) end,
        mini_cards = function(box) return layout.mini_cards(box, frame.scale) end,
    }
end

return layout
