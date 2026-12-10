local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local replay = require("poker/ui/models/replay")

local hand_model = {}

local HERO_SEAT = 1
local EXPLAIN_LINES = 4
local BOARD_SLOTS = 5
local STREET_PREFIX = "street_"
local STREET_NAMES = { "preflop", "flop", "turn", "river" }
local PART_SEPARATOR = " · "
local ALL_IN_ACTIONS = { bet = true, raise = true }
local BLIND = "blind"
local SAVE_ID = "toggle_bookmark"

function hand_model.initial()
    return { street = 1 }
end

local function clamp(index, run)
    return math.max(1, math.min(index, #run.streets))
end

function hand_model.press(state, data, id)
    local run = replay.build(data.record, data.hero_seat or HERO_SEAT)
    if id == "street_prev" then return { street = clamp(state.street - 1, run) } end
    if id == "street_next" then return { street = clamp(state.street + 1, run) } end
    local picked = type(id) == "string" and tonumber(id:match("^" .. STREET_PREFIX .. "(%d+)$"))
    if picked then return { street = clamp(picked, run) } end
    return state
end

local function name_of(t, record, seat, hero_seat)
    if seat == hero_seat then return t("ui.hand.you") end
    local shown = format.with_hero(record.roster or {}, hero_seat, t("ui.hand.you"))
    return format.table_names(shown)[seat] or t("ui.seat.unknown")
end

local function action_key(action, you)
    local kind = action.all_in and ALL_IN_ACTIONS[action.action] and "all_in" or action.action
    return (you and "ui.replay.you." or "ui.replay.act.") .. kind
end

local function action_line(t, record, hero_seat, action)
    local you = action.seat == hero_seat
    return t(action_key(action, you), {
        name = name_of(t, record, action.seat, hero_seat), amount = common.money(action.amount),
    })
end

local function award_lines(t, record, hero_seat, run)
    local lines = {}
    for _, award in ipairs(run.awards) do
        lines[#lines + 1] = t("ui.hand.award", {
            name = name_of(t, record, award.winners[1], hero_seat),
            amount = common.money(award.amount),
        })
    end
    return lines
end

local function net_line(t, net)
    if net == 0 then return t("ui.result.even") end
    return t(net > 0 and "ui.result.won" or "ui.result.lost", { amount = common.money(math.abs(net)) })
end

local function review_blocks(t, review)
    local explain = common.optional_text(t, review.explain and review.explain.key,
        review.explain and review.explain.params)
    local out = { { kind = "text", bold = true, before = 4, text = t("ui.hand.decision", {
        action = t("ui.hand.verb." .. review.chosen.type), verdict = t("ui.verdict." .. review.verdict) }) } }
    if explain then
        out[#out + 1] = { kind = "text", ink = "dark", max_lines = EXPLAIN_LINES, before = 4, text = explain }
    end
    out[#out + 1] = { kind = "text", size = "s", ink = "dark", before = 4, text = t("ui.hand.numbers", {
        equity = common.percent(review.equity), odds = common.percent(review.pot_odds) }) }
    return out
end

local function append(list, extra)
    for _, item in ipairs(extra) do list[#list + 1] = item end
end

local function kind_of(action)
    return action.all_in and ALL_IN_ACTIONS[action.action] and "all_in" or action.action
end

local function judges(review, action)
    local chosen = review.chosen.type
    return chosen == action.action or chosen == kind_of(action)
end

-- A review belongs to the hero action of its own kind, scanning forward from the one before it. Without a
-- match it falls back to the next hero action that has no review yet.
local function review_slots(reviews, hero_actions)
    local slots, cursor = {}, 1
    for _, review in ipairs(reviews) do
        local found
        for index = cursor, #hero_actions do
            if judges(review, hero_actions[index]) then found = index break end
        end
        found = found or math.min(cursor, #hero_actions)
        if found > 0 then
            slots[hero_actions[found]] = slots[hero_actions[found]] or {}
            table.insert(slots[hero_actions[found]], review)
            cursor = found + 1
        end
    end
    return slots
end

local function hero_decisions(street, hero_seat)
    local out = {}
    for _, action in ipairs(street.actions) do
        if action.seat == hero_seat and action.action ~= BLIND then out[#out + 1] = action end
    end
    return out
end

local function street_blocks(t, data, hero_seat, street)
    local reviews = replay.reviews_by_street(data.record)[street.street] or {}
    local slots = review_slots(reviews, hero_decisions(street, hero_seat))
    local out = {}
    for _, action in ipairs(street.actions) do
        local you = action.seat == hero_seat
        out[#out + 1] = { kind = "text", bold = you, before = 4, text = action_line(t, data.record, hero_seat, action) }
        for _, review in ipairs(slots[action] or {}) do append(out, review_blocks(t, review)) end
    end
    if #out == 0 then out[1] = { kind = "text", ink = "dark", before = 4, text = t("ui.replay.quiet") } end
    return out
end

local function result_blocks(t, data, hero_seat, run)
    local lines = award_lines(t, data.record, hero_seat, run)
    local out = {}
    if #lines > 0 then
        out[1] = { kind = "text", before = 12, text = table.concat(lines, "\n") }
    end
    out[#out + 1] = { kind = "text", bold = true, before = 8, text = net_line(t, run.net) }
    return out
end

local function tab_items(t, run, selected)
    local items = {}
    for index, name in ipairs(STREET_NAMES) do
        items[index] = { id = STREET_PREFIX .. index, label = t("ui.street." .. name), selected = index == selected,
            disabled = index > #run.streets }
    end
    return items
end

local function context_line(t, data, street)
    local record, parts = data.record, { t("ui.replay.pot_at", { amount = common.money(street.pot) }) }
    if data.venue then parts[#parts + 1] = data.venue.name end
    if record.day then parts[#parts + 1] = t("ui.history.day", { n = record.day }) end
    if record.position then parts[#parts + 1] = record.position end
    return #parts > 0 and table.concat(parts, PART_SEPARATOR) or nil
end

local function footer_of(t, data)
    local saved = data.bookmarked == true
    return { {
        label = t(saved and "ui.hand.unsave" or "ui.hand.save"), style = saved and "outline" or "filled",
        disabled = data.record.id == nil, go = { effect = SAVE_ID, id = data.record.id },
    } }
end

function hand_model.page(state, data, t)
    local hero_seat = data.hero_seat or HERO_SEAT
    local run = replay.build(data.record, hero_seat)
    local index = clamp(state.street, run)
    local street = run.streets[index]
    local blocks = {
        { kind = "heading", text = t("ui.hand.title", { n = data.record.hand_number }),
            sub = context_line(t, data, street) },
        { kind = "tabs", items = tab_items(t, run, index) },
        { kind = "cards", cards = street.board, slots = BOARD_SLOTS, before = 8 },
        { kind = "cards", cards = run.hero_cards or {}, size = "board" },
    }
    append(blocks, street_blocks(t, data, hero_seat, street))
    if index == #run.streets then append(blocks, result_blocks(t, data, hero_seat, run)) end
    return { id = "hand", back = true, blocks = blocks, footer = footer_of(t, data) }
end

return hand_model
