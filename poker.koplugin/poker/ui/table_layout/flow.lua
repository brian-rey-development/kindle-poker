local layout = require("poker/ui/layout")

local flow = {}

flow.SEAT = { w = 272, h = 94, bet_h = 27, tab = 3 }
flow.BUTTON_ROW = 72
flow.STATUS_H = 64
flow.BOTTOM_PAD = 8

local HEADER_H = 48
local POT_H = 32
local HERO_ZONE_H = 152
local LOOSE_GAP = 6
local TIGHT_GAP = 4
local SEAT_H = flow.SEAT.h

local ROWS = {
    { "header", HEADER_H }, { "gap_top", LOOSE_GAP }, { "row_a", SEAT_H }, { "gap_rows", TIGHT_GAP },
    { "row_b", SEAT_H }, { "gap_board", LOOSE_GAP }, { "board", layout.CARD_SIZES.board.h },
    { "gap_pot", TIGHT_GAP }, { "pot", POT_H }, { "gap_seat", TIGHT_GAP }, { "seat_b", SEAT_H },
    { "gap_hero", LOOSE_GAP }, { "hero", HERO_ZONE_H },
    { "bottom", flow.STATUS_H + flow.BUTTON_ROW + flow.BOTTOM_PAD },
}
local SLACK_GAPS = { "gap_top", "gap_rows", "gap_board", "gap_pot", "gap_seat", "gap_hero" }

flow.REF_HEIGHT = 0
for _, entry in ipairs(ROWS) do flow.REF_HEIGHT = flow.REF_HEIGHT + entry[2] end

function flow.heights(scale, height)
    local sizes, used = {}, 0
    for _, entry in ipairs(ROWS) do
        sizes[entry[1]] = layout.scaled(entry[2], scale)
        used = used + sizes[entry[1]]
    end
    local slack = math.max(height - used, 0)
    local share = math.floor(slack / #SLACK_GAPS)
    for _, key in ipairs(SLACK_GAPS) do sizes[key] = sizes[key] + share end
    sizes.gap_hero = sizes.gap_hero + slack - share * #SLACK_GAPS
    return sizes
end

function flow.positions(sizes)
    local ys, y = {}, 0
    for _, entry in ipairs(ROWS) do
        ys[entry[1]] = y
        y = y + sizes[entry[1]]
    end
    return ys
end

return flow
