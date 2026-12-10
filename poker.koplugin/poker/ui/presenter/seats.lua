local action_kinds = require("poker/core/engine/action_kinds")
local event_types = require("poker/core/engine/event_types")
local format = require("poker/ui/format")
local replay = require("poker/stats/replay")
local seat_states = require("poker/ui/seat_states")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local seats = {}

local BET_VERBS = {
    [action_kinds.CALL] = true, [action_kinds.BET] = true, [action_kinds.RAISE] = true, [action_kinds.ALL_IN] = true,
}
local STATE_TEXT_KEYS = {
    [statuses.FOLDED] = "ui.table.folded", [statuses.ALL_IN] = "ui.action.all_in", [statuses.OUT] = "ui.seat.out",
}

local function find_player(state, seat)
    for _, player in ipairs(state.players) do
        if player.seat == seat then return player end
    end
    return nil
end

function seats.street_events(log)
    local by_seat, shown = {}, {}
    for _, event in ipairs(log) do
        if event.type == event_types.STREET_DEALT then
            by_seat = {}
        elseif event.type == event_types.ACTED
            or (event.type == event_types.BLIND_POSTED and event.kind ~= event_types.BLIND.ANTE) then
            by_seat[event.seat] = event
        elseif event.type == event_types.SHOWN then
            shown[event.seat] = event.cards
        end
    end
    return by_seat, shown
end

function seats.fresh(pending)
    local set = {}
    for _, event in ipairs(pending or {}) do
        if event.type == event_types.ACTED then set[event.seat] = true end
    end
    return set
end

local function bet_verb(event)
    if not event then return nil end
    if event.type == event_types.BLIND_POSTED then return replay.BLIND_ACTION end
    return BET_VERBS[event.action] and event.action or nil
end

local function bet_model(ctx, player, event, fresh)
    if ctx.over then return nil end
    local committed = player.committed or 0
    if committed <= 0 then
        if not (event and event.action == action_kinds.CHECK) then return nil end
        return { text = ctx.t("ui.last.check"), check = true }
    end
    local verb, amount = bet_verb(event), ctx.fmt(committed)
    return {
        text = verb and ctx.t("ui.last." .. verb, { amount = amount }) or amount, amount_text = amount,
        fresh = fresh[player.seat] == true, folded = player.status == statuses.FOLDED,
    }
end

local function seat_state(player, to_act)
    if player.status == statuses.OUT or player.status == statuses.FOLDED then return player.status end
    if to_act then return seat_states.TO_ACT end
    return player.status == statuses.ALL_IN and seat_states.ALL_IN or seat_states.ACTIVE
end

local function state_text(ctx, state)
    local key = STATE_TEXT_KEYS[state]
    return key and ctx.t(key) or nil
end

local function base_seat(ctx, player, by_seat, fresh)
    local to_act = ctx.state.to_act == player.seat
    local state = seat_state(player, to_act)
    return {
        seat = player.seat,
        position = ctx.positions[player.seat],
        stack = player.stack,
        stack_text = ctx.fmt(player.stack),
        state = state,
        state_text = state_text(ctx, state),
        is_button = ctx.state.button == player.seat,
        to_act = to_act,
        bet = bet_model(ctx, player, by_seat[player.seat], fresh),
    }
end

local function seat_model(ctx, player, by_seat, shown, fresh)
    return util.merge(base_seat(ctx, player, by_seat, fresh), {
        name = ctx.names[player.seat] or ctx.t("ui.seat.unknown"),
        status = player.status,
        cards = shown[player.seat],
    })
end

function seats.opponents(ctx, by_seat, shown, fresh)
    local out = {}
    for _, player in ipairs(ctx.state.players) do
        if player.seat ~= ctx.hero_seat then
            out[#out + 1] = seat_model(ctx, player, by_seat, shown, fresh)
        end
    end
    table.sort(out, function(a, b) return a.seat < b.seat end)
    return out
end

local function coach_model(ctx)
    local advice = ctx.turn.advice
    if not (ctx.settings.coach and advice) or ctx.over then return nil end
    local equity = format.percent(advice.equity)
    local text = advice.explain and ctx.t(advice.explain.key, advice.explain.params) or nil
    local numbers = ctx.t("ui.coach.equity", { value = equity })
    if advice.pot_odds and advice.pot_odds > 0 then
        numbers = ctx.t("ui.coach.numbers", { equity = equity, odds = format.percent(advice.pot_odds) })
    end
    return { numbers = numbers, text = text, equity = advice.equity, pot_odds = advice.pot_odds }
end

function seats.hero(ctx, by_seat, fresh)
    local player = find_player(ctx.state, ctx.hero_seat)
    return util.merge(base_seat(ctx, player, by_seat, fresh), {
        name = ctx.t("ui.hero.name"),
        cards = player.hole or {},
        committed = player.committed or 0,
        coach = coach_model(ctx),
    })
end

return seats
