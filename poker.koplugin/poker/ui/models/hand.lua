local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local replay = require("poker/ui/models/replay")

local hand_model = {}

local HERO_SEAT = 1
local ACTION_LINES = 9
local EXPLAIN_LINES = 4
local BOARD_SLOTS = 5

function hand_model.initial()
    return { street = 1 }
end

function hand_model.press(state, data, id)
    local run = replay.build(data.record, data.hero_seat or HERO_SEAT)
    if id == "street_prev" then return { street = math.max(1, state.street - 1) } end
    if id == "street_next" then return { street = math.min(#run.streets, state.street + 1) } end
    return state
end

local function name_of(t, record, seat, hero_seat)
    if seat == hero_seat then return t("ui.hand.you") end
    for _, info in ipairs(record.roster or {}) do
        if info.seat == seat then return format.first_name(info.name) end
    end
    return t("ui.seat.unknown")
end

local function action_line(t, record, hero_seat, action)
    local key = action.action == "blind" and "ui.last.blind" or "ui.last." .. action.action
    return t("ui.hand.line", {
        name = name_of(t, record, action.seat, hero_seat), action = t(key, { amount = common.money(action.amount) }),
    })
end

local function result_lines(t, record, hero_seat, run)
    local lines = {}
    for _, award in ipairs(run.awards) do
        lines[#lines + 1] = t("ui.hand.award", {
            name = name_of(t, record, award.winners[1], hero_seat), amount = common.money(award.amount),
        })
    end
    return lines
end

local function net_line(t, net)
    if net == 0 then return t("ui.result.even") end
    return t(net > 0 and "ui.result.won" or "ui.result.lost", { amount = common.money(math.abs(net)) })
end

local function review_blocks(t, reviews)
    local out = {}
    for _, review in ipairs(reviews or {}) do
        out[#out + 1] = { kind = "text", bold = true, before = 14, text = t("ui.hand.decision", {
            action = t("ui.hand.verb." .. review.chosen.type), verdict = t("ui.verdict." .. review.verdict) }) }
        local explain = common.optional_text(t, review.explain and review.explain.key, review.explain and
            review.explain.params)
        if explain then
            out[#out + 1] = { kind = "text", ink = "dark", max_lines = EXPLAIN_LINES, before = 4, text = explain }
        end
        out[#out + 1] = { kind = "text", size = "s", ink = "dark", before = 4, text = t("ui.hand.numbers", {
            equity = common.percent(review.equity), odds = common.percent(review.pot_odds) }) }
    end
    return out
end

local function street_lines(t, record, hero_seat, street)
    local lines = {}
    for index, action in ipairs(street.actions) do lines[index] = action_line(t, record, hero_seat, action) end
    return lines
end

local function body_blocks(t, data, hero_seat, run, street, last)
    local lines = street_lines(t, data.record, hero_seat, street)
    if last then
        for _, line in ipairs(result_lines(t, data.record, hero_seat, run)) do lines[#lines + 1] = line end
    end
    local blocks = { { kind = "text", max_lines = ACTION_LINES, before = 10, text = table.concat(lines, "\n") } }
    if last then
        blocks[#blocks + 1] = { kind = "text", bold = true, before = 10, text = net_line(t, run.net) }
    end
    for _, block in ipairs(review_blocks(t, replay.reviews_by_street(data.record)[street.street])) do
        blocks[#blocks + 1] = block
    end
    return blocks
end

function hand_model.page(state, data, t)
    local hero_seat = data.hero_seat or HERO_SEAT
    local run = replay.build(data.record, hero_seat)
    local index = math.max(1, math.min(state.street, #run.streets))
    local street = run.streets[index]
    local last = index == #run.streets
    local blocks = {
        { kind = "heading", text = t("ui.street." .. street.street),
            sub = t("ui.hand.sub", { hand = data.record.hand_number, pot = common.money(street.pot) }) },
        { kind = "hand_cards", hero = run.hero_cards or {}, board = street.board, slots = BOARD_SLOTS, before = 8 },
    }
    for _, block in ipairs(body_blocks(t, data, hero_seat, run, street, last)) do blocks[#blocks + 1] = block end
    return {
        id = "hand", back = true, blocks = blocks,
        footer = {
            { label = t("ui.hand.prev"), id = "street_prev", disabled = index <= 1 },
            { label = t("ui.hand.next"), id = "street_next", style = "filled", disabled = index >= #run.streets },
        },
    }
end

return hand_model
