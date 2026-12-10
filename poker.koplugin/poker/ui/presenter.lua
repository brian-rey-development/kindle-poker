local format = require("poker/ui/format")
local view = require("poker/core/engine/view")

local presenter = {}

local HERO_SEAT = 1
local MIN_SEATED_FOR_POSITIONS = 2
local POSITION_LABELS = { btn = "BTN", sb = "SB", bb = "BB", utg = "UTG", mp = "HJ", co = "CO" }
local STATE_TEXT_KEYS = { folded = "ui.table.folded", all_in = "ui.action.all_in", out = "ui.seat.out" }
local BET_VERBS = { call = true, bet = true, raise = true, all_in = true }
local SLOT_OF = { fold = 1, check = 2, call = 2, next = 2, bet = 3, raise = 3, all_in = 3 }
local SLOT_COUNT = 3
local POSITION_HELP = { { "btn", "BTN" }, { "sb", "SB" }, { "bb", "BB" }, { "utg", "UTG" }, { "hj", "HJ" },
    { "co", "CO" } }
local SIZE_PRESETS = {
    { id = "half", numerator = 1, denominator = 2, key = "ui.size.half" },
    { id = "two_thirds", numerator = 2, denominator = 3, key = "ui.size.two_thirds" },
    { id = "pot", numerator = 1, denominator = 1, key = "ui.size.pot" },
}
local DEFAULT_PRESET = "two_thirds"
local MIN_GRANULARITY = 1

local function position_labels(state)
    local button, seated = state.players[state.button], 0
    for _, player in ipairs(state.players) do
        if player.status ~= "out" then seated = seated + 1 end
    end
    if not button or button.status == "out" or seated < MIN_SEATED_FOR_POSITIONS then return {} end
    local out = {}
    for seat, id in pairs(view.positions(state)) do out[seat] = POSITION_LABELS[id] end
    return out
end

local function context(session, state, settings, turn)
    local hero_seat = settings.hero_seat or HERO_SEAT
    local shown = format.with_hero(session.roster or {}, hero_seat, settings.t("ui.hero.name"))
    local roster = {}
    for _, info in ipairs(shown) do roster[info.seat] = info end
    local money = settings.amounts ~= "chips" and session.level == nil
    return {
        t = settings.t, fmt = money and format.money or format.chips, money = money, session = session, state = state,
        settings = settings, turn = turn or {}, roster = roster, hero_seat = hero_seat,
        names = format.table_names(shown), positions = position_labels(state),
    }
end

local function find_player(state, seat)
    for _, player in ipairs(state.players) do
        if player.seat == seat then return player end
    end
    return nil
end

local function is_over(state)
    return state.to_act == nil
end

local function street_events(log)
    local by_seat, shown = {}, {}
    for _, event in ipairs(log) do
        if event.type == "street_dealt" then
            by_seat = {}
        elseif event.type == "acted" or (event.type == "blind_posted" and event.kind ~= "ante") then
            by_seat[event.seat] = event
        elseif event.type == "shown" then
            shown[event.seat] = event.cards
        end
    end
    return by_seat, shown
end

local function fresh_seats(pending)
    local set = {}
    for _, event in ipairs(pending or {}) do
        if event.type == "acted" then set[event.seat] = true end
    end
    return set
end

local function bet_verb(event)
    if not event then return nil end
    if event.type == "blind_posted" then return "blind" end
    return BET_VERBS[event.action] and event.action or nil
end

local function bet_model(ctx, player, event, fresh)
    if is_over(ctx.state) then return nil end
    local committed = player.committed or 0
    if committed <= 0 then
        if not (event and event.action == "check") then return nil end
        return { text = ctx.t("ui.last.check"), check = true }
    end
    local verb, amount = bet_verb(event), ctx.fmt(committed)
    return {
        text = verb and ctx.t("ui.last." .. verb, { amount = amount }) or amount, amount_text = amount,
        fresh = fresh[player.seat] == true, folded = player.status == "folded",
    }
end

local function seat_state(player, to_act)
    if player.status == "out" or player.status == "folded" then return player.status end
    if to_act then return "to_act" end
    return player.status == "all_in" and "all_in" or "active"
end

local function state_text(ctx, state)
    local key = STATE_TEXT_KEYS[state]
    return key and ctx.t(key) or nil
end

local function seat_model(ctx, player, by_seat, shown, fresh)
    local to_act = ctx.state.to_act == player.seat
    local state = seat_state(player, to_act)
    return {
        seat = player.seat,
        name = ctx.names[player.seat] or ctx.t("ui.seat.unknown"),
        position = ctx.positions[player.seat],
        stack = player.stack,
        stack_text = ctx.fmt(player.stack),
        status = player.status,
        state = state,
        state_text = state_text(ctx, state),
        cards = shown[player.seat],
        is_button = ctx.state.button == player.seat,
        to_act = to_act,
        bet = bet_model(ctx, player, by_seat[player.seat], fresh),
    }
end

local function opponent_models(ctx, by_seat, shown, fresh)
    local out = {}
    for _, player in ipairs(ctx.state.players) do
        if player.seat ~= ctx.hero_seat then
            out[#out + 1] = seat_model(ctx, player, by_seat, shown, fresh)
        end
    end
    table.sort(out, function(a, b) return a.seat < b.seat end)
    return out
end

local function total_pot(state)
    local total = 0
    for _, pot in ipairs(state.pots or {}) do total = total + pot.amount end
    for _, player in ipairs(state.players) do total = total + (player.committed or 0) end
    return total
end

local function awarded_total(log)
    local total, found = 0, false
    for _, event in ipairs(log or {}) do
        if event.type == "pot_awarded" then
            total, found = total + event.amount, true
        end
    end
    return found and total or nil
end

local function result_net(ctx)
    local first, last
    for _, event in ipairs(ctx.state.log or {}) do
        if event.type == "hand_started" then first = event end
        if event.type == "hand_ended" then last = event end
    end
    if not (first and last) then return nil end
    return last.stacks[ctx.hero_seat] - first.stacks[ctx.hero_seat]
end

local function result_status(ctx)
    local net = result_net(ctx)
    if net == nil then return nil end
    if net == 0 then return { kind = "result", text = ctx.t("ui.result.even") } end
    local key = net > 0 and "ui.result.won" or "ui.result.lost"
    return { kind = "result", text = ctx.t(key, { amount = ctx.fmt(math.abs(net)) }) }
end

local function thinking_status(ctx)
    local info = ctx.roster[ctx.state.to_act] or {}
    local name = ctx.names[ctx.state.to_act] or info.name or ctx.t("ui.seat.unknown")
    return { kind = "thinking", text = ctx.t("ui.status.thinking", { name = name }) }
end

local function status_model(ctx)
    if is_over(ctx.state) then return result_status(ctx) end
    if ctx.state.to_act ~= ctx.hero_seat then return thinking_status(ctx) end
    return nil
end

local function coach_model(ctx)
    local advice = ctx.turn.advice
    if not (ctx.settings.coach and advice) or is_over(ctx.state) then return nil end
    local equity = format.percent(advice.equity)
    local text = advice.explain and ctx.t(advice.explain.key, advice.explain.params) or nil
    local numbers = ctx.t("ui.coach.equity", { value = equity })
    if advice.pot_odds and advice.pot_odds > 0 then
        numbers = ctx.t("ui.coach.numbers", { equity = equity, odds = format.percent(advice.pot_odds) })
    end
    return { numbers = numbers, text = text, equity = advice.equity, pot_odds = advice.pot_odds }
end

local function hero_model(ctx, by_seat, fresh)
    local player = find_player(ctx.state, ctx.hero_seat)
    local to_act = ctx.state.to_act == ctx.hero_seat
    local state = seat_state(player, to_act)
    return {
        seat = ctx.hero_seat,
        name = ctx.t("ui.hero.name"),
        position = ctx.positions[ctx.hero_seat],
        cards = player.hole or {},
        stack = player.stack,
        stack_text = ctx.fmt(player.stack),
        committed = player.committed or 0,
        state = state,
        state_text = state_text(ctx, state),
        bet = bet_model(ctx, player, by_seat[ctx.hero_seat], fresh),
        is_button = ctx.state.button == ctx.hero_seat,
        to_act = to_act,
        coach = coach_model(ctx),
    }
end

local function all_in_confirm(ctx, amount)
    return { kind = "all_in", prompt = ctx.t("ui.confirm.all_in", { amount = ctx.fmt(amount) }),
        accept = ctx.t("ui.action.all_in") }
end

local function chips_to_add(legal, hero)
    return math.min(legal.call - hero.committed, hero.stack)
end

local function call_button(ctx, legal, hero)
    local added = chips_to_add(legal, hero)
    local button = {
        id = "call", label = ctx.t("ui.action.call"), detail = ctx.fmt(added), primary = true,
        action = { type = "call" },
    }
    if added >= hero.stack then
        button.confirm = { kind = "all_in", prompt = ctx.t("ui.confirm.all_in_call", { amount = ctx.fmt(added) }),
            accept = ctx.t("ui.action.call") }
    end
    return button
end

local function check_button(ctx)
    return { id = "check", label = ctx.t("ui.action.check"), primary = true, action = { type = "check" } }
end

local function fold_button(ctx, legal)
    local button = { id = "fold", label = ctx.t("ui.action.fold"), action = { type = "fold" } }
    if legal.check then
        button.confirm = {
            kind = "free_fold", prompt = ctx.t("ui.confirm.free_fold"), accept = ctx.t("ui.action.fold"),
        }
    end
    return button
end

local function sizing_button(ctx, legal)
    local bet = legal.bet ~= nil
    return {
        id = bet and "bet" or "raise", label = ctx.t(bet and "ui.action.bet" or "ui.action.raise"),
        opens_sizing = true,
    }
end

local function all_in_button(ctx, legal)
    return {
        id = "all_in", label = ctx.t("ui.action.all_in"), detail = ctx.fmt(legal.all_in), action = { type = "all_in" },
        confirm = all_in_confirm(ctx, legal.all_in),
    }
end

local function covers_call_all_in(legal, hero)
    return legal.call ~= nil and chips_to_add(legal, hero) >= hero.stack
end

local function legal_buttons(ctx, hero)
    local legal = ctx.turn.legal
    if is_over(ctx.state) then
        local key = ctx.turn.session_over and "ui.action.finish" or "ui.action.next_hand"
        return { { id = "next", label = ctx.t(key), primary = true } }
    end
    if not (legal and hero.to_act) then return {} end
    local out = { fold_button(ctx, legal) }
    out[#out + 1] = legal.check and check_button(ctx) or (legal.call and call_button(ctx, legal, hero)) or nil
    if legal.raise or legal.bet then
        out[#out + 1] = sizing_button(ctx, legal)
    elseif legal.all_in and not covers_call_all_in(legal, hero) then
        out[#out + 1] = all_in_button(ctx, legal)
    end
    return out
end

local function idle_key(ctx, hero, slot)
    local current_bet = ctx.state.current_bet or 0
    if slot == 1 then return "ui.action.fold" end
    if slot == 2 then return current_bet > hero.committed and "ui.action.call" or "ui.action.check" end
    return current_bet > 0 and "ui.action.raise" or "ui.action.bet"
end

local function idle_button(ctx, hero, slot)
    return { id = "idle", slot = slot, label = ctx.t(idle_key(ctx, hero, slot)), primary = slot == 2, disabled = true }
end

local function action_buttons(ctx, hero)
    local filled = {}
    for _, button in ipairs(legal_buttons(ctx, hero)) do filled[SLOT_OF[button.id]] = button end
    local out = {}
    for slot = 1, SLOT_COUNT do
        out[slot] = filled[slot] or idle_button(ctx, hero, slot)
        out[slot].slot = slot
    end
    return out
end

local function granularity(state)
    return math.max((state.config and state.config.small_blind) or MIN_GRANULARITY, MIN_GRANULARITY)
end

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function snap(value, unit)
    return math.floor(value / unit + 0.5) * unit
end

local function preset_total(ctx, preset, range, hero)
    local legal = ctx.turn.legal
    local to_call = legal.call and chips_to_add(legal, hero) or 0
    local raw = ctx.state.current_bet + (total_pot(ctx.state) + to_call) * preset.numerator / preset.denominator
    return clamp(snap(raw, granularity(ctx.state)), range.min, range.max)
end

local function sizing_options(ctx, range, hero)
    local all_in = ctx.turn.legal.all_in or range.max
    local out, seen = {}, {}
    for _, preset in ipairs(SIZE_PRESETS) do
        local total = preset_total(ctx, preset, range, hero)
        if total < all_in and not seen[total] then
            seen[total] = true
            out[#out + 1] = { id = preset.id, total = total, label = ctx.t(preset.key), detail = ctx.fmt(total) }
        end
    end
    out[#out + 1] = { id = "all_in", total = all_in, label = ctx.t("ui.action.all_in"), detail = ctx.fmt(all_in),
        all_in = true }
    return out
end

local function default_total(options, range)
    for _, option in ipairs(options) do
        if option.id == DEFAULT_PRESET then return option.total end
    end
    return options[1] and options[1].total or range.min
end

local function describe_total(ctx, kind, range, all_in)
    return function(total)
        local value = clamp(total, range.min, range.max)
        if value >= all_in then
            return { total = all_in, all_in = true, action = { type = "all_in" },
                label = ctx.t("ui.sizing.all_in"), detail = ctx.fmt(all_in), confirm = all_in_confirm(ctx, all_in) }
        end
        return { total = value, all_in = false, action = { type = kind, amount = value },
            label = ctx.t(kind == "bet" and "ui.sizing.bet" or "ui.sizing.raise_to"), detail = ctx.fmt(value) }
    end
end

local function sizing_model(ctx, hero)
    local legal = ctx.turn.legal
    if not (legal and hero.to_act) or is_over(ctx.state) then return nil end
    local range = legal.raise or legal.bet
    if not range then return nil end
    local kind = legal.raise and "raise" or "bet"
    local all_in = legal.all_in or range.max
    local options = sizing_options(ctx, range, hero)
    return {
        kind = kind, min = range.min, max = range.max, step = ctx.state.config.big_blind,
        options = options, default = default_total(options, range),
        describe = describe_total(ctx, kind, range, all_in),
    }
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
    local awarded = is_over(ctx.state) and awarded_total(ctx.state.log) or nil
    local pot = awarded or total_pot(ctx.state)
    return pot, ctx.fmt(pot)
end

local function positions_help(ctx)
    local out = {}
    for index, entry in ipairs(POSITION_HELP) do
        local prefix = "ui.table.position." .. entry[1]
        out[index] = { label = entry[2], title = ctx.t(prefix .. ".title"), text = ctx.t(prefix .. ".text") }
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
    local by_seat, shown = street_events(state.log or {})
    local fresh = fresh_seats(ctx.turn.pending_events)
    local hero = hero_model(ctx, by_seat, fresh)
    local pot, pot_text = pot_model(ctx)
    return {
        header = header_model(ctx),
        seats = opponent_models(ctx, by_seat, shown, fresh),
        board = state.board,
        pot = pot,
        pot_text = pot_text,
        hero = hero,
        actions = action_buttons(ctx, hero),
        sizing = sizing_model(ctx, hero),
        status = status_model(ctx),
        hand_over = is_over(state),
        labels = labels_model(ctx),
        pending_events = ctx.turn.pending_events or {},
    }
end

return presenter
