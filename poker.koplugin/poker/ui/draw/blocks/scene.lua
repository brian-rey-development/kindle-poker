local cards = require("poker/ui/draw/cards")
local ink = require("poker/ui/draw/ink")
local util = require("poker/ui/draw/blocks/util")

-- A poker situation. The block is { seats, rows, caption } and every part is optional.
--   seats   six of { id, title, stack, note, hero, mark }, drawn as two rows around the table
--   rows    lists of groups { label, cards = { { card, id, mark } } }
--   caption one line under the cards, like the pot
-- mark is "picked", "right", "wrong" or "faded". An id makes the card or seat tappable.
local scene = {}

local SEATS_PER_ROW = 3
local SEAT_HEIGHT = 72
local SEAT_GAP = 8
local SEAT_RADIUS = 8
local SEAT_LINES = 3
local ROW_GAP = 10
local LABEL_WIDTH = 132
local SHORT_LABEL_WIDTH = 30
local GROUP_GAP = 36
local TAIL = 6
local MARK_FRAME = 6
local BADGE = 26
local THIN, THICK = 2, 5

-- The bottom row reads right to left, so the six seats go around clockwise.
local SEAT_CELLS = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 3, 2 }, { 2, 2 }, { 1, 2 } }

local function seats_height(l)
    return 2 * math.max(l.px(SEAT_HEIGHT), l.touch_min) + l.px(SEAT_GAP)
end

local function rows_height(l, rows)
    return #rows * l.cards.puzzle.h + (#rows - 1) * l.px(ROW_GAP)
end

function scene.measure(_, l, block)
    local parts = {}
    if block.seats then parts[#parts + 1] = seats_height(l) end
    if block.rows and #block.rows > 0 then parts[#parts + 1] = rows_height(l, block.rows) end
    if block.caption then parts[#parts + 1] = util.line_height(l.text.m) end
    local total = l.px(TAIL)
    for index, h in ipairs(parts) do total = total + h + (index > 1 and l.px(ROW_GAP) or 0) end
    return total
end

local function seat_rects(l, block, rect)
    local gap, h = l.px(SEAT_GAP), math.max(l.px(SEAT_HEIGHT), l.touch_min)
    local w = math.floor((rect.w - gap * (SEATS_PER_ROW - 1)) / SEATS_PER_ROW)
    local out = {}
    for index = 1, #block.seats do
        local column, row = SEAT_CELLS[index][1], SEAT_CELLS[index][2]
        out[index] = { x = rect.x + (column - 1) * (w + gap), y = rect.y + (row - 1) * (h + gap), w = w, h = h }
    end
    return out
end

local function cards_top(l, block, rect)
    return rect.y + (block.seats and seats_height(l) + l.px(ROW_GAP) or 0)
end

local function group_width(l, group)
    local count = #group.cards
    return count * l.cards.puzzle.w + (count - 1) * l.cards.puzzle.gap
end

local function label_width(l, row)
    return l.px(#row > 1 and SHORT_LABEL_WIDTH or LABEL_WIDTH)
end

local function row_width(l, row)
    local total = (#row - 1) * l.px(GROUP_GAP)
    for _, group in ipairs(row) do total = total + label_width(l, row) + group_width(l, group) end
    return total
end

-- Calls visit(card, box) for every card and label(text, box) for every group label.
local function each_card(l, block, rect, visit, label)
    local metrics, y = l.cards.puzzle, cards_top(l, block, rect)
    for _, row in ipairs(block.rows or {}) do
        local x = #row > 1 and rect.x + math.floor((rect.w - row_width(l, row)) / 2) or rect.x
        for _, group in ipairs(row) do
            if label then label(group.label, { x = x, y = y, w = label_width(l, row), h = metrics.h }) end
            x = x + label_width(l, row)
            for index, card in ipairs(group.cards) do
                local left = x + (index - 1) * (metrics.w + metrics.gap)
                visit(card, { x = left, y = y, w = metrics.w, h = metrics.h })
            end
            x = x + group_width(l, group) + l.px(GROUP_GAP)
        end
        y = y + metrics.h + l.px(ROW_GAP)
    end
end

function scene.controls(l, block, rect)
    local out = {}
    for index, box in ipairs(block.seats and seat_rects(l, block, rect) or {}) do
        local id = block.seats[index].id
        if id then out[#out + 1] = { id = id, rect = box } end
    end
    each_card(l, block, rect, function(card, box)
        if card.id then out[#out + 1] = { id = card.id, rect = box } end
    end)
    return out
end

local function outset(l, box, amount)
    local by = l.px(amount)
    return { x = box.x - by, y = box.y - by, w = box.w + 2 * by, h = box.h + 2 * by }
end

local function paint_cross(canvas, l, box)
    local size = l.px(BADGE)
    local badge = { x = box.x, y = box.y + box.h - size, w = size, h = size }
    canvas:round_fill(badge, math.floor(size / 2), ink.BLACK)
    canvas:text("\195\151", { x = badge.x, w = badge.w, align = "center", size = l.text.m, bold = true,
        ink = ink.WHITE, baseline = util.baseline(badge.y, badge.h, l.text.m) })
end

-- E-ink has no color, so a right card gets a thick black frame, a picked one the same while the answer is
-- still open, a wrong one a cross, and the rest fade to gray.
local function paint_card(canvas, l, card, box)
    local metrics = l.cards.puzzle
    cards.face_up(canvas, card.card, box, metrics, card.mark == "faded")
    if card.mark == "picked" or card.mark == "right" then
        canvas:frame(outset(l, box, MARK_FRAME - 1), l.px(THICK), metrics.radius + l.px(MARK_FRAME), ink.BLACK)
    elseif card.mark == "wrong" then
        paint_cross(canvas, l, box)
    end
end

local function seat_lines(seat)
    return { seat.title, seat.stack, seat.note or "" }
end

local function paint_seat_text(canvas, l, seat, box, shade)
    local line_h = math.floor(box.h / SEAT_LINES)
    for index, text in ipairs(seat_lines(seat)) do
        util.put(canvas, text, { x = box.x, w = box.w, align = "center", size = l.text.s, bold = index ~= 2,
            ink = shade, baseline = util.baseline(box.y + (index - 1) * line_h, line_h, l.text.s) })
    end
end

-- The hero seat is black. The right seat gets a thick frame around it.
local function paint_seat(canvas, l, seat, box)
    local radius = l.px(SEAT_RADIUS)
    if seat.hero then
        canvas:round_fill(box, radius, ink.BLACK)
    else
        canvas:frame(box, l.px(THIN), radius, ink.BLACK)
    end
    paint_seat_text(canvas, l, seat, box, seat.hero and "white" or "black")
    if seat.mark == "right" then
        canvas:frame(outset(l, box, MARK_FRAME - 1), l.px(THICK), radius + l.px(MARK_FRAME), ink.BLACK)
    elseif seat.mark == "wrong" then
        paint_cross(canvas, l, box)
    end
end

local function paint_label(canvas, l, text, box)
    if not text then return end
    util.put(canvas, text, { x = box.x, w = box.w, size = l.text.s, bold = true, ink = "dark",
        baseline = util.baseline(box.y, box.h, l.text.s) })
end

local function paint_caption(canvas, l, block, rect)
    if not block.caption then return end
    local line_h = util.line_height(l.text.m)
    util.put(canvas, block.caption, { x = rect.x, w = rect.w, size = l.text.m, bold = true,
        baseline = util.baseline(rect.y + rect.h - l.px(TAIL) - line_h, line_h, l.text.m) })
end

function scene.paint(canvas, l, block, rect)
    for index, box in ipairs(block.seats and seat_rects(l, block, rect) or {}) do
        paint_seat(canvas, l, block.seats[index], box)
    end
    each_card(l, block, rect, function(card, box) paint_card(canvas, l, card, box) end,
        function(text, box) paint_label(canvas, l, text, box) end)
    paint_caption(canvas, l, block, rect)
end

return scene
