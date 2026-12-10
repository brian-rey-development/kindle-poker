local actions = require("poker/ui/presenter/actions")
local common = require("poker/ui/models/common")
local event_types = require("poker/core/engine/event_types")
local format = require("poker/ui/format")
local replay = require("poker/stats/replay")
local seats = require("poker/ui/presenter/seats")
local session_engine = require("poker/core/engine/session")
local sizing = require("poker/ui/presenter/sizing")
local statuses = require("poker/core/engine/statuses")
local view = require("poker/core/engine/view")

local presenter = {}

local HERO_SEAT = session_engine.HUMAN_SEAT
local MIN_SEATED_FOR_POSITIONS = 2
local POSITION_ORDER = { "btn", "sb", "bb", "utg", "mp", "co" }

local function position_labels(state)
    local button, seated = state.players[state.button], 0
    for _, player in ipairs(state.players) do
        if player.status ~= statuses.OUT then seated = seated + 1 end
    end
    if not button or button.status == statuses.OUT or seated < MIN_SEATED_FOR_POSITIONS then return {} end
    local out = {}
    for seat, id in pairs(view.positions(state)) do out[seat] = view.POSITION_LABELS[id] end
    return out
end

local function total_pot(state)
    local total = 0
    for _, pot in ipairs(state.pots or {}) do total = total + pot.amount end
    for _, player in ipairs(state.players) do total = total + (player.committed or 0) end
    return total
end

local function context(session, state, settings, turn)
    local hero_seat = settings.hero_seat or HERO_SEAT
    local money = settings.amounts ~= "chips" and session.level == nil
    return {
        t = settings.t, fmt = money and format.money or format.chips, money = money, session = session, state = state,
        settings = settings, turn = turn or {}, hero_seat = hero_seat, positions = position_labels(state),
        over = state.to_act == nil, pot_total = total_pot(state),
        names = format.seat_names(session.roster or {}, hero_seat, settings.t("ui.hero.name")),
    }
end

local function awarded_total(log)
    local total, found = 0, false
    for _, event in ipairs(log or {}) do
        if event.type == event_types.POT_AWARDED then
            total, found = total + event.amount, true
        end
    end
    return found and total or nil
end

local function result_status(ctx)
    local net = replay.net(ctx.state.log or {}, ctx.hero_seat)
    if net == nil then return nil end
    return { kind = "result", text = common.net_text(ctx.t, net, ctx.fmt) }
end

local function thinking_status(ctx)
    local name = ctx.names[ctx.state.to_act] or ctx.t("ui.seat.unknown")
    return { kind = "thinking", text = ctx.t("ui.status.thinking", { name = name }) }
end

local function status_model(ctx)
    if ctx.over then return result_status(ctx) end
    if ctx.state.to_act ~= ctx.hero_seat and ctx.settings.show_thinking ~= false then return thinking_status(ctx) end
    return nil
end

local function blinds_text(ctx)
    local config = ctx.state.config
    return format.blinds(config.small_blind, config.big_blind, ctx.money)
end

local function field_text(ctx, field)
    local params = { remaining = format.chips(field.remaining), entrants = format.chips(field.entrants),
        paid = format.chips(field.paid) }
    if field.final_table then return ctx.t("ui.header.final_table", params) end
    return ctx.t(field.in_the_money and "ui.header.field_paid" or "ui.header.field", params)
end

local function header_model(ctx)
    local level = ctx.session.level
    local blinds = blinds_text(ctx)
    local key = level and "ui.header.level" or "ui.header.hand"
    local field = ctx.session.field
    return {
        hand_number = ctx.state.hand_number,
        blinds_text = blinds,
        text = ctx.t(key, { hand = ctx.state.hand_number, level = level, blinds = blinds }),
        field_text = field and field_text(ctx, field) or nil,
        in_the_money = field and field.in_the_money or false,
    }
end

local function pot_model(ctx)
    local awarded = ctx.over and awarded_total(ctx.state.log) or nil
    local pot = awarded or ctx.pot_total
    return pot, ctx.fmt(pot)
end

local function positions_help(ctx)
    local out = {}
    for index, id in ipairs(POSITION_ORDER) do
        local label = view.POSITION_LABELS[id]
        local prefix = "ui.table.position." .. label:lower()
        out[index] = { label = label, title = ctx.t(prefix .. ".title"), text = ctx.t(prefix .. ".text") }
    end
    return out
end

local function labels_model(ctx)
    return {
        pot = ctx.t("ui.pot"), menu = ctx.t("ui.header.menu"),
        back = ctx.t("ui.action.back"), positions = positions_help(ctx),
    }
end

function presenter.table_model(session, state, settings, turn)
    local ctx = context(session, state, settings, turn)
    local by_seat, shown = seats.street_events(state.log or {})
    local fresh = seats.fresh(ctx.turn.pending_events)
    local hero = seats.hero(ctx, by_seat, fresh)
    local pot, pot_text = pot_model(ctx)
    return {
        header = header_model(ctx), seats = seats.opponents(ctx, by_seat, shown, fresh), board = state.board,
        pot = pot, pot_text = pot_text, hero = hero, actions = actions.buttons(ctx, hero),
        sizing = sizing.model(ctx, hero), status = status_model(ctx), hand_over = state.to_act == nil,
        labels = labels_model(ctx), pending_events = ctx.turn.pending_events or {},
    }
end

return presenter
