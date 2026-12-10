local core_cards = require("poker/core/cards")
local metrics = require("poker/ui/draw/metrics")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local layout = {}

layout.PLATE_HEADER, layout.HERO_HEADER = 32, 36

local REF_WIDTH = 600
local MM_PER_INCH = 25.4
local MIN_TOUCH_MM = 9
local LONE_SEATS = 2

local MARGIN = 16
local EVEN_WEIGHT = 1
local SEAT = { w = 272, h = 94, bet_h = 27, tab = 3 }
local HERO_BOX_H = 98
local BADGE_TARGET_W = 90
local CARD_GAP = 8
local CARD_SIZES = {
    hero = { w = 92, h = 126, rank = 58, suit = 62, pad = 9, gap = 10 },
    board = { w = 80, h = 108, rank = 46, suit = 54, pad = 8, gap = CARD_GAP },
    mini = { w = 38, h = 52, rank = 22, suit = 20, pad = 4, gap = 4 },
}
local TEXT_SIZES = { l = 26, m = 20, s = 16 }
local BUTTON_ROW = 72
local SIZING_ROW = 64
local SIZING_GAP = 8
local STATUS_H = 64
local BOTTOM_PAD = 8
local MENU_W = 112
local HELP_W = 60
local CARD_BORDER = 2.5
local MIN_BORDER = 2
local CARD_RADIUS_RATIO = 0.1

local HEADER_H = 48
local POT_H = 32
local HERO_ZONE_H = 152
local LOOSE_GAP = 6
local TIGHT_GAP = 4

local FLOW = {
    { "header", HEADER_H }, { "gap_top", LOOSE_GAP }, { "row_a", SEAT.h }, { "gap_rows", TIGHT_GAP },
    { "row_b", SEAT.h }, { "gap_board", LOOSE_GAP }, { "board", CARD_SIZES.board.h }, { "gap_pot", TIGHT_GAP },
    { "pot", POT_H }, { "gap_seat", TIGHT_GAP }, { "seat_b", SEAT.h }, { "gap_hero", LOOSE_GAP },
    { "hero", HERO_ZONE_H },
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

local function scaled(units, scale)
    return util.round(units * scale)
end

local function centered(outer, inner)
    return math.floor((outer - inner) / 2)
end

layout.scaled = scaled

function layout.frame(width, height, ref_height, margin_units)
    local scale = math.min(width / REF_WIDTH, height / ref_height)
    local origin = centered(width, REF_WIDTH * scale)
    local margin = scaled(margin_units, scale)
    return {
        scale = scale, screen_width = width, origin = origin, left = origin + margin,
        width = scaled(REF_WIDTH, scale) - 2 * margin, px = function(units) return scaled(units, scale) end,
    }
end

function layout.text_metrics(sizes, scale)
    local out = {}
    for name, size in pairs(sizes) do out[name] = scaled(size, scale) end
    return out
end

function layout.even(count)
    local weights = {}
    for index = 1, count do weights[index] = EVEN_WEIGHT end
    return weights
end

function layout.min_touch_px(dpi)
    return math.ceil(MIN_TOUCH_MM * dpi / MM_PER_INCH)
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

local TOWARD = { TL = "right", ML = "right", TR = "left", MR = "left", TC = "center", B = "center" }

local function seat_slots(frame, ys, sizes)
    local w, h = scaled(SEAT.w, frame.scale), sizes.row_a
    local left, right = frame.left, frame.left + frame.width - w
    local center = frame.left + centered(frame.width, w)
    return {
        TL = rect(left, ys.row_a, w, h), TR = rect(right, ys.row_a, w, h), TC = rect(center, ys.row_a, w, h),
        ML = rect(left, ys.row_b, w, h), MR = rect(right, ys.row_b, w, h), B = rect(center, ys.seat_b, w, h),
    }
end

local function badge_target(frame, box, header_units, touch_min)
    local height = touch_min
    local width = math.max(touch_min, scaled(BADGE_TARGET_W, frame.scale))
    local center = box.y + math.floor(scaled(header_units, frame.scale) / 2)
    return rect(box.x, math.max(center - math.floor(height / 2), 0), width, height)
end

local function seat_parts(frame, slot, name, touch_min)
    local bet_h, tab = scaled(SEAT.bet_h, frame.scale), scaled(SEAT.tab, frame.scale)
    local box_h = slot.h - bet_h + tab
    local box, bet
    if name == "B" then
        bet = rect(slot.x, slot.y, slot.w, bet_h)
        box = rect(slot.x, slot.y + bet_h - tab, slot.w, box_h)
    else
        box = rect(slot.x, slot.y, slot.w, box_h)
        bet = rect(slot.x, slot.y + box_h - tab, slot.w, bet_h)
    end
    return { slot = slot, box = box, bet = bet, toward = TOWARD[name],
        badge = badge_target(frame, box, layout.PLATE_HEADER, touch_min) }
end

local function card_row(kind, scale, count, place)
    local size = CARD_SIZES[kind]
    local w, h, gap = scaled(size.w, scale), scaled(size.h, scale), scaled(size.gap, scale)
    local total = count * w + (count - 1) * gap
    local x, y = place(total, h)
    local out = {}
    for index = 1, count do out[index] = rect(x + (index - 1) * (w + gap), y, w, h) end
    return out, total
end

local function board_cards(frame, y)
    return (card_row("board", frame.scale, core_cards.BOARD_SIZE, function(total)
        return frame.left + centered(frame.width, total), y
    end))
end

local function hero_block(frame, ys, sizes, touch_min)
    local box = rect(frame.origin, ys.hero, frame.screen_width - 2 * frame.origin, sizes.hero)
    local cards, total = card_row("hero", frame.scale, core_cards.HAND_SIZE, function(_, h)
        return frame.left, box.y + centered(box.h, h)
    end)
    local y, h = cards[1].y, cards[1].h
    local info_x = frame.left + total + scaled(MARGIN, frame.scale)
    local info_w = frame.left + frame.width - info_x
    local info_h = scaled(HERO_BOX_H, frame.scale)
    local info = rect(info_x, y + h - info_h, info_w, info_h)
    local bet_h = scaled(SEAT.bet_h, frame.scale)
    local bet = rect(info_x, info.y - bet_h + scaled(SEAT.tab, frame.scale), info_w, bet_h)
    return { rect = box, cards = cards, info = info, bet = bet, toward = "left",
        badge = badge_target(frame, info, layout.HERO_HEADER, touch_min) }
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

local function centered_rows(slot, ys, sizes)
    local span = ys.row_b + sizes.row_b - ys.row_a
    return rect(slot.x, ys.row_a + centered(span, slot.h), slot.w, slot.h)
end

local function seat_layout(frame, ys, sizes, count, touch_min)
    local slots = seat_slots(frame, ys, sizes)
    local seats, parts = {}, {}
    for index, name in ipairs(SLOTS_BY_COUNT[count]) do
        local slot = count <= LONE_SEATS and centered_rows(slots[name], ys, sizes) or slots[name]
        seats[index] = slot
        parts[index] = seat_parts(frame, slot, name, touch_min)
    end
    return seats, parts
end

local function header_block(width, sizes, scale, touch_min)
    local menu_w = scaled(MENU_W, scale)
    local height = math.max(sizes.header, touch_min)
    local help_w = math.max(scaled(HELP_W, scale), touch_min)
    return rect(0, 0, width, sizes.header), rect(width - menu_w, 0, menu_w, height),
        rect(width - menu_w - help_w, 0, help_w, height)
end

local function mini_cards(box, scale)
    return (card_row("mini", scale, core_cards.HAND_SIZE, function(total, h)
        return box.x + box.w - scaled(MARGIN, scale) - total, box.y + centered(box.h, h)
    end))
end

local function frame_fields(options, frame, touch_min)
    return {
        width = options.width, height = options.height, scale = frame.scale, left = frame.left,
        content_width = frame.width, touch_min = touch_min, gap = scaled(metrics.BUTTON_GAP, frame.scale),
        text = layout.text_metrics(TEXT_SIZES, frame.scale), cards = card_metrics(frame.scale), px = frame.px,
        mini_cards = function(box) return mini_cards(box, frame.scale) end,
    }
end

function layout.compute(options)
    local count = options.opponents
    assert(count >= 1 and count <= state.MAX_OPPONENTS, "opponents must be 1.." .. state.MAX_OPPONENTS)
    local frame = layout.frame(options.width, options.height, REF_HEIGHT, MARGIN)
    local sizes = flow_heights(frame.scale, options.height)
    local ys = flow_positions(sizes)
    local touch_min = layout.min_touch_px(options.dpi)
    local out = util.merge(frame_fields(options, frame, touch_min), bottom_block(frame, ys, sizes))
    out.header, out.menu, out.help = header_block(options.width, sizes, frame.scale, touch_min)
    out.seats, out.seat_parts = seat_layout(frame, ys, sizes, count, touch_min)
    out.board = board_cards(frame, ys.board)
    out.pot = rect(frame.left, ys.pot, frame.width, sizes.pot)
    out.hero = hero_block(frame, ys, sizes, touch_min)
    return out
end

return layout
