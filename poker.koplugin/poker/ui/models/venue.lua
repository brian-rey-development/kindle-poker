local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local lines = require("poker/ui/models/lines")
local payouts = require("poker/career/payouts")
local staking = require("poker/career/staking")
local career_state = require("poker/career/state")

local venue_model = {}

local NAMES_SHOWN = 3
local FACT_BEFORE = 6
local FIRST_PLACE = 1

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

local function is_staked(data)
    return staking.covers(data.career, data.venue)
end

local function is_locked(data)
    return not is_staked(data) and not data.career.unlocked_venues[data.venue.id]
end

local function is_closed(data)
    return not calendar.is_open(data.venue, data.career.day)
end

function venue_model.initial(_, data)
    local limits = venue_model.limits(data.venue, data.career.bankroll)
    return { amount = clamp(common.default_buy_in(data.venue, limits.low, limits.high), limits) }
end

local function can_enter(data, limits)
    return not is_locked(data) and not is_closed(data) and (is_staked(data) or limits.can_sit)
end

function venue_model.press(state, data, id)
    local limits = venue_model.limits(data.venue, data.career.bankroll)
    if id == "buyin_up" then return { amount = clamp(state.amount + limits.step, limits) } end
    if id == "buyin_down" then return { amount = clamp(state.amount - limits.step, limits) } end
    if id == "sit" and can_enter(data, limits) then
        local amount = is_staked(data) and 0 or state.amount
        return state, { effect = "sit", venue_id = data.venue.id, amount = amount }
    end
    return state
end

local function rake_text(t, venue)
    return t("ui.venue.rake_value", { percent = venue.rake.percent, cap = format.money(venue.rake.cap) })
end

local function fact(label, value)
    return { kind = "fact", label = label, value = value }
end

local function tournament_facts(t, venue)
    return {
        fact(t("ui.venue.players"), t("ui.venue.players_paid",
            { players = format.chips(venue.field), paid = format.chips(payouts.places(venue)) })),
        fact(t("ui.venue.first_prize"), format.money(payouts.prize(venue, FIRST_PLACE))),
        fact(t("ui.venue.day"), lines.weekday(t, venue.weekday)),
    }
end

local function cash_facts(t, venue)
    local out = { fact(t("ui.venue.table"), t("ui.venue.seats", { n = venue.seats })) }
    if venue.rake then out[#out + 1] = fact(t("ui.venue.rake"), rake_text(t, venue)) end
    return out
end

local function fact_blocks(t, venue)
    local out = { fact(t("ui.venue.blinds"), common.stakes(venue)) }
    out[1].before = FACT_BEFORE
    local more = common.is_tournament(venue) and tournament_facts(t, venue) or cash_facts(t, venue)
    for _, block in ipairs(more) do out[#out + 1] = block end
    return out
end

local function regulars_text(t, data)
    local met, unknown = {}, 0
    for _, character in ipairs(data.characters) do
        if data.career.met[character.id] then
            met[#met + 1] = character.name
        else
            unknown = unknown + 1
        end
    end
    if #met == 0 then return t("ui.venue.regulars_none") end
    local shown = { unpack(met, 1, NAMES_SHOWN) }
    local more = unknown + #met - #shown
    local names = table.concat(shown, ", ")
    if more <= 0 then return names end
    return t("ui.venue.regulars_more", { names = names, n = more })
end

local function stepper_block(t, data, state, limits)
    local remaining = data.career.bankroll - state.amount
    return {
        kind = "stepper", value = format.money(state.amount),
        sub = t("ui.venue.remaining", { amount = format.money(remaining) }),
        minus = { id = "buyin_down", disabled = state.amount <= limits.low },
        plus = { id = "buyin_up", disabled = state.amount >= limits.high },
        before = 4,
    }
end

local function fixed_entry_blocks(t, data, state)
    return {
        { kind = "text", size = "l", bold = true, text = format.money(state.amount) },
        { kind = "text", size = "s", ink = "dark", before = 4, text = t("ui.venue.remaining",
            { amount = format.money(data.career.bankroll - state.amount) }) },
    }
end

local function buy_in_blocks(t, data, state, limits)
    if not limits.can_sit then
        return { { kind = "text", bold = true, before = 18, text = t("ui.venue.cannot_sit", {
            missing = format.money(limits.low - data.career.bankroll), bankroll = format.money(data.career.bankroll),
        }) } }
    end
    local label_key = common.is_tournament(data.venue) and "ui.venue.entry" or "ui.venue.buy_in"
    local out = { { kind = "text", size = "s", ink = "dark", text = t(label_key), before = 16, keep_next = true } }
    local body = limits.fixed and fixed_entry_blocks(t, data, state) or { stepper_block(t, data, state, limits) }
    for _, block in ipairs(body) do out[#out + 1] = block end
    return out
end

local function requirement_text(t, blocker)
    if blocker.kind == "bankroll" then
        return t("ui.venue.need_bankroll", { need = format.money(blocker.need), have = format.money(blocker.have) })
    end
    if blocker.kind == "reputation" then
        return t("ui.venue.need_reputation", { need = format.chips(blocker.need), have = format.chips(blocker.have) })
    end
    return t("ui.venue.need_invitation")
end

local function requirement_blocks(t, data)
    local out = { { kind = "text", size = "s", ink = "dark", before = 16, text = t("ui.venue.need_title") } }
    for _, blocker in ipairs(access.blockers(data.career, data.venue, career_state.worth(data.career))) do
        out[#out + 1] = { kind = "text", bold = true, max_lines = 2, text = requirement_text(t, blocker) }
    end
    return out
end

local function closed_blocks(t, data)
    local days = calendar.days_until(data.venue, data.career.day)
    local weekday = lines.weekday_of(t, data.career.day + days)
    return { { kind = "text", bold = true, before = 18, text = t("ui.venue.closed_today", { weekday = weekday }) } }
end

local function staked_blocks(t, data)
    local name = lines.full_name(data.by_id, data.career.stake.backer)
    return { { kind = "text", before = 16, max_lines = 3, text = t("ui.venue.staked_entry", { name = name }) } }
end

local function invited_blocks(t, data)
    local host = data.career.invitations[data.venue.id]
    if not host then return {} end
    return { fact(t("ui.venue.invitation"), lines.full_name(data.by_id, host)) }
end

local function status_blocks(t, data, state, limits)
    if is_locked(data) then return requirement_blocks(t, data) end
    if is_closed(data) then return closed_blocks(t, data) end
    if is_staked(data) then return staked_blocks(t, data) end
    return buy_in_blocks(t, data, state, limits)
end

local function footer_of(t, data, state, limits)
    if not can_enter(data, limits) then return nil end
    local label = t("ui.venue.sit", { amount = format.money(state.amount) })
    if is_staked(data) then
        label = t("ui.venue.enter_staked")
    elseif common.is_tournament(data.venue) then
        label = t("ui.venue.enter", { amount = format.money(state.amount) })
    end
    return { { id = "sit", label = label, style = "filled", size = "l" } }
end

function venue_model.page(state, data, t)
    local venue, limits = data.venue, venue_model.limits(data.venue, data.career.bankroll)
    local kind_key = common.is_tournament(venue) and "ui.venue.kind_tournament" or "ui.venue.kind_cash"
    local blocks = {
        { kind = "heading", text = venue.name, sub = t(kind_key) },
        { kind = "picture", illustration = venue.id },
    }
    for _, group in ipairs({ fact_blocks(t, venue), status_blocks(t, data, state, limits), invited_blocks(t, data) }) do
        for _, block in ipairs(group) do blocks[#blocks + 1] = block end
    end
    blocks[#blocks + 1] = { kind = "text", before = 18, text = venue.intro }
    blocks[#blocks + 1] = { kind = "text", size = "s", ink = "dark", before = 14, text = t("ui.venue.regulars") }
    blocks[#blocks + 1] = { kind = "text", bold = true, max_lines = 2, text = regulars_text(t, data) }
    return { id = "venue", back = true, blocks = blocks, footer = footer_of(t, data, state, limits) }
end

return venue_model
