local cards = require("poker/core/cards")
local format = require("poker/ui/format")
local scene = require("poker/academy/scene")
local view = require("poker/core/engine/view")

-- The scene block of a dataset scene. options is { tap = "cards" | "seat", mark_card, mark_seat }, where the
-- mark functions say how a card code or a position looks right now.
local scene_view = {}

local function no_mark()
    return nil
end

local function group(label, text, options)
    local out = { label = label, cards = {} }
    for index, code in ipairs(scene.codes(text)) do
        out.cards[index] = {
            card = assert(cards.parse(code)), mark = options.mark_card(code),
            id = options.tap == "cards" and "card:" .. code or nil,
        }
    end
    return out
end

local function hands_row(t, hands, options)
    local out = {}
    for index, hand in ipairs(hands) do
        out[index] = group(t("ui.academy.hand." .. hand.id), hand.cards, options)
    end
    return out
end

local function rows_of(t, shown, options)
    local rows = {}
    if shown.board then rows[#rows + 1] = { group(t("ui.academy.board"), shown.board, options) } end
    if shown.hands then rows[#rows + 1] = hands_row(t, shown.hands, options) end
    if shown.hero then rows[#rows + 1] = { group(t("ui.academy.your_cards"), shown.hero, options) } end
    return rows
end

local function note_of(t, seat)
    if seat.action then
        return t("ui.academy.action." .. seat.action, { amount = seat.amount and format.chips(seat.amount) or "" })
    end
    if seat.blind then return t("ui.academy.blind", { amount = format.chips(seat.blind) }) end
    return nil
end

local function seat_of(t, seat, options)
    local name = view.POSITION_LABELS[seat.position]
    return {
        title = seat.hero and t("ui.academy.you_at", { position = name }) or name,
        stack = format.chips(seat.stack), note = note_of(t, seat), hero = seat.hero,
        mark = options.mark_seat(seat.position),
        id = options.tap == "seat" and "seat:" .. seat.position or nil,
    }
end

local function seats_of(t, shown, options)
    if not shown.table then return nil end
    local out = {}
    for index, seat in ipairs(scene.seats(shown)) do out[index] = seat_of(t, seat, options) end
    return out
end

local function caption_of(t, shown)
    return format.join(
        shown.pot and t("ui.academy.pot", { amount = format.chips(shown.pot) }),
        shown.bet and t("ui.academy.bet", { amount = format.chips(shown.bet) })
    )
end

function scene_view.block(t, shown, options, before)
    options = options or {}
    local full = { tap = options.tap, mark_card = options.mark_card or no_mark,
        mark_seat = options.mark_seat or no_mark }
    return { kind = "scene", seats = seats_of(t, shown, full), rows = rows_of(t, shown, full),
        caption = caption_of(t, shown), before = before }
end

return scene_view
