local common = require("poker/ui/models/common")

local venue_model = {}

local NAMES_SHOWN = 3
local FACT_BEFORE = 6

function venue_model.limits(venue, bankroll)
    local low = venue.buy_in.min
    local high = math.min(venue.buy_in.max, bankroll)
    return {
        low = low, high = high, can_sit = bankroll >= low, fixed = venue.buy_in.min == venue.buy_in.max,
        step = common.buy_in_step(venue),
    }
end

local function clamp(value, limits)
    return math.max(limits.low, math.min(limits.high, value))
end

function venue_model.initial(_, data)
    local limits = venue_model.limits(data.venue, data.career.bankroll)
    return { amount = clamp(common.default_buy_in(data.venue, limits.low, limits.high), limits) }
end

function venue_model.press(state, data, id)
    local limits = venue_model.limits(data.venue, data.career.bankroll)
    if id == "buyin_up" then return { amount = clamp(state.amount + limits.step, limits) } end
    if id == "buyin_down" then return { amount = clamp(state.amount - limits.step, limits) } end
    if id == "sit" then
        return state, { effect = "sit", venue_id = data.venue.id, amount = state.amount }
    end
    return state
end

local function rake_text(t, venue)
    return t("ui.venue.rake_value", { percent = venue.rake.percent, cap = common.money(venue.rake.cap) })
end

local function fact_blocks(t, venue)
    local out = {
        { kind = "fact", label = t("ui.venue.blinds"), value = common.stakes(venue), before = FACT_BEFORE },
        { kind = "fact", label = t("ui.venue.table"), value = t("ui.venue.seats", { n = venue.seats }) },
    }
    if venue.rake then
        out[#out + 1] = { kind = "fact", label = t("ui.venue.rake"), value = rake_text(t, venue) }
    end
    return out
end

local function regulars_text(t, data)
    local met, unknown = {}, 0
    for _, character in ipairs(data.characters) do
        if data.career.met[character.id] then
            met[#met + 1] = character.nickname
        else
            unknown = unknown + 1
        end
    end
    if #met == 0 then return t("ui.venue.regulars_none", { n = unknown }) end
    local shown = { unpack(met, 1, NAMES_SHOWN) }
    local more = unknown + #met - #shown
    local names = table.concat(shown, ", ")
    if more <= 0 then return names end
    return t("ui.venue.regulars_more", { names = names, n = more })
end

local function stepper_block(t, data, state, limits)
    local remaining = data.career.bankroll - state.amount
    return {
        kind = "stepper", value = common.money(state.amount),
        sub = t("ui.venue.remaining", { amount = common.money(remaining) }),
        minus = { id = "buyin_down", disabled = state.amount <= limits.low },
        plus = { id = "buyin_up", disabled = state.amount >= limits.high },
        before = 4,
    }
end

local function buy_in_blocks(t, data, state, limits)
    if not limits.can_sit then
        return { { kind = "text", bold = true, before = 18, text = t("ui.venue.cannot_sit", {
            missing = common.money(limits.low - data.career.bankroll), bankroll = common.money(data.career.bankroll),
        }) } }
    end
    local label_key = common.is_tournament(data.venue) and "ui.venue.entry" or "ui.venue.buy_in"
    local out = { { kind = "text", size = "s", ink = "dark", text = t(label_key), before = 16 } }
    if limits.fixed then
        out[#out + 1] = { kind = "text", size = "l", bold = true, text = common.money(state.amount) }
        out[#out + 1] = { kind = "text", size = "s", ink = "dark", before = 4, text = t("ui.venue.remaining",
            { amount = common.money(data.career.bankroll - state.amount) }) }
        return out
    end
    out[#out + 1] = stepper_block(t, data, state, limits)
    return out
end

local function footer_of(t, state, limits)
    if not limits.can_sit then return nil end
    return { { id = "sit", label = t("ui.venue.sit", { amount = common.money(state.amount) }), style = "filled",
        size = "l" } }
end

function venue_model.page(state, data, t)
    local venue, limits = data.venue, venue_model.limits(data.venue, data.career.bankroll)
    local kind_key = common.is_tournament(venue) and "ui.venue.kind_tournament" or "ui.venue.kind_cash"
    local blocks = {
        { kind = "heading", text = venue.name, sub = t(kind_key) },
        { kind = "text", text = venue.intro },
    }
    for _, block in ipairs(fact_blocks(t, venue)) do blocks[#blocks + 1] = block end
    blocks[#blocks + 1] = { kind = "text", size = "s", ink = "dark", before = 14, text = t("ui.venue.regulars") }
    blocks[#blocks + 1] = { kind = "text", bold = true, max_lines = 2, text = regulars_text(t, data) }
    for _, block in ipairs(buy_in_blocks(t, data, state, limits)) do blocks[#blocks + 1] = block end
    return { id = "venue", back = true, blocks = blocks, footer = footer_of(t, state, limits) }
end

return venue_model
