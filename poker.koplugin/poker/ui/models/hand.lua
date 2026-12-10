local action_kinds = require("poker/core/engine/action_kinds")
local build = require("poker/ui/models/blocks")
local cards = require("poker/core/cards")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local replay = require("poker/stats/replay")
local session = require("poker/core/engine/session")
local state_engine = require("poker/core/engine/state")
local util = require("poker/core/util")
local verdicts = require("poker/core/verdicts")

local hand_model = {}

local GAP = build.GAP
local HERO_SEAT = session.HUMAN_SEAT
local EXPLAIN_LINES = 4
local STREET_PREFIX = "street_"
local SAVE_ID = "toggle_bookmark"

function hand_model.initial()
    return { street = 1 }
end

function hand_model.press(state, data, id)
    local run = replay.build(data.record, data.hero_seat or HERO_SEAT)
    if id == "street_prev" then return { street = util.clamp(state.street - 1, 1, #run.streets) } end
    if id == "street_next" then return { street = util.clamp(state.street + 1, 1, #run.streets) } end
    local picked = type(id) == "string" and tonumber(id:match("^" .. STREET_PREFIX .. "(%d+)$"))
    if picked then return { street = util.clamp(picked, 1, #run.streets) } end
    return state
end

local function kind_of(action)
    return action.all_in and action_kinds.AGGRESSIVE[action.action] and action_kinds.ALL_IN or action.action
end

-- A blind is a forced bet, so it shows the same picture.
local function picture_of(action)
    local kind = kind_of(action)
    return kind == replay.BLIND_ACTION and action_kinds.BET or kind
end

local function name_of(ctx, seat)
    return ctx.names[seat] or ctx.t("ui.seat.unknown")
end

local function action_line(ctx, action)
    local prefix = action.seat == ctx.hero_seat and "ui.replay.you." or "ui.replay.act."
    return ctx.t(prefix .. kind_of(action), { name = name_of(ctx, action.seat), amount = format.money(action.amount) })
end

local function award_lines(ctx, run)
    local out = {}
    for _, award in ipairs(run.awards) do
        out[#out + 1] = ctx.t("ui.hand.award", {
            name = name_of(ctx, award.winners[1]), amount = format.money(award.amount),
        })
    end
    return out
end

local function review_blocks(t, review)
    local explain = common.optional_text(t, review.explain and review.explain.key,
        review.explain and review.explain.params)
    local decision = t("ui.hand.decision", {
        action = t("ui.hand.verb." .. review.chosen.type), verdict = t("ui.verdict." .. review.verdict) })
    local warning = review.verdict ~= verdicts.GOOD and "alert" or nil
    local out = { build.text(decision, GAP.TIGHT, { bold = true, icon = warning, indent = true }) }
    if explain then
        out[#out + 1] = build.text(explain, GAP.TIGHT, { ink = "dark", max_lines = EXPLAIN_LINES, indent = true })
    end
    out[#out + 1] = build.small(t("ui.hand.numbers", {
        equity = format.percent(review.equity), odds = format.percent(review.pot_odds) }), GAP.TIGHT,
        { indent = true })
    return out
end

local function judges(review, action)
    local chosen = review.chosen.type
    return chosen == action.action or chosen == kind_of(action)
end

-- A review belongs to the hero action of its own kind, scanning forward from the one before it. Without a
-- match it falls back to the next hero action that has no review yet.
local function slot_of(review, hero_actions, cursor)
    for index = cursor, #hero_actions do
        if judges(review, hero_actions[index]) then return index end
    end
    return math.min(cursor, #hero_actions)
end

local function review_slots(reviews, hero_actions)
    local slots, cursor = {}, 1
    for _, review in ipairs(reviews) do
        local found = slot_of(review, hero_actions, cursor)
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
        if action.seat == hero_seat and action.action ~= replay.BLIND_ACTION then out[#out + 1] = action end
    end
    return out
end

local function street_blocks(ctx, street)
    local reviews = replay.reviews_by_street(ctx.record)[street.street] or {}
    local slots = review_slots(reviews, hero_decisions(street, ctx.hero_seat))
    local out = {}
    for _, action in ipairs(street.actions) do
        local you = action.seat == ctx.hero_seat
        out[#out + 1] = build.text(action_line(ctx, action), GAP.TIGHT,
            { bold = you, action_icon = picture_of(action) })
        for _, review in ipairs(slots[action] or {}) do common.append(out, review_blocks(ctx.t, review)) end
    end
    if #out == 0 then out[1] = build.text(ctx.t("ui.replay.quiet"), GAP.TIGHT, { ink = "dark" }) end
    return out
end

local function result_blocks(ctx, run)
    local awards = award_lines(ctx, run)
    local out = {}
    if #awards > 0 then
        out[1] = build.text(table.concat(awards, "\n"), GAP.PARAGRAPH)
    end
    out[#out + 1] = build.text(common.net_text(ctx.t, run.net, format.money), GAP.STEP, { bold = true })
    return out
end

local function street_tabs(t, run, selected)
    local entries = {}
    for index, name in ipairs(state_engine.STREETS) do
        entries[index] = { name = index, label = t("ui.street." .. name), disabled = index > #run.streets }
    end
    return build.tabs(STREET_PREFIX, entries, selected)
end

local function context_line(t, data, street)
    local record = data.record
    return format.join(
        t("ui.replay.pot_at", { amount = format.money(street.pot) }),
        data.venue and data.venue.name,
        record.day and lines.day(t, record.day),
        record.position
    )
end

local function footer_of(t, data)
    local saved = data.bookmarked == true
    return { {
        label = t(saved and "ui.hand.unsave" or "ui.hand.save"), style = saved and "outline" or "filled",
        icon = saved and "bookmark_filled" or "bookmark", disabled = data.record.id == nil,
        go = { effect = SAVE_ID, id = data.record.id },
    } }
end

local function context_of(t, data)
    local hero_seat = data.hero_seat or HERO_SEAT
    return { t = t, record = data.record, hero_seat = hero_seat,
        names = format.seat_names(data.record.roster or {}, hero_seat, t("ui.hero.name")) }
end

function hand_model.page(state, data, t)
    local ctx = context_of(t, data)
    local run = replay.build(data.record, ctx.hero_seat)
    local index = util.clamp(state.street, 1, #run.streets)
    local street = run.streets[index]
    local blocks = {
        { kind = "heading", text = t("ui.hand.title", { n = data.record.hand_number }),
            sub = context_line(t, data, street) },
        street_tabs(t, run, index),
        { kind = "cards", cards = street.board, slots = cards.BOARD_SIZE, before = GAP.STEP },
        { kind = "cards", cards = run.hero_cards or {}, size = "board" },
    }
    common.append(blocks, street_blocks(ctx, street))
    if index == #run.streets then common.append(blocks, result_blocks(ctx, run)) end
    return { id = "hand", back = true, blocks = blocks, footer = footer_of(t, data) }
end

return hand_model
