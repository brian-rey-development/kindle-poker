local format = require("poker/ui/format")

local presenter = {}

local HERO_SEAT = 1
local SIZE_PRESETS = {
    { id = "half", numerator = 1, denominator = 2, key = "ui.size.half" },
    { id = "two_thirds", numerator = 2, denominator = 3, key = "ui.size.two_thirds" },
    { id = "pot", numerator = 1, denominator = 1, key = "ui.size.pot" },
}
local DEFAULT_PRESET = "two_thirds"
local MIN_GRANULARITY = 1

local function context(session, state, settings, turn)
    local roster = {}
    for _, info in ipairs(session.roster or {}) do roster[info.seat] = info end
    local money = settings.amounts ~= "chips" and session.level == nil
    return {
        t = settings.t, fmt = money and format.money or format.chips, money = money, session = session, state = state,
        settings = settings, turn = turn or {}, roster = roster, hero_seat = settings.hero_seat or HERO_SEAT,
        names = format.table_names(session.roster or {}),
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

local function last_action_text(ctx, event)
    if event.type == "blind_posted" then
        return ctx.t("ui.last.blind", { amount = ctx.fmt(event.amount) })
    end
    local amount = event.action == "call" and event.added or event.to
    return ctx.t("ui.last." .. event.action, { amount = ctx.fmt(amount) })
end

local function last_action(ctx, player, event, fresh)
    if event then
        return { text = last_action_text(ctx, event), fresh = fresh[player.seat] == true }
    end
    if player.status == "folded" then
        return { text = ctx.t("ui.last.fold"), fresh = false }
    end
    return nil
end

local function seat_model(ctx, player, by_seat, shown, fresh)
    return {
        seat = player.seat,
        name = ctx.names[player.seat] or ctx.t("ui.seat.unknown"),
        stack = player.stack,
        stack_text = ctx.fmt(player.stack),
        status = player.status,
        out_text = player.status == "out" and ctx.t("ui.seat.out") or nil,
        cards = shown[player.seat],
        is_button = ctx.state.button == player.seat,
        to_act = ctx.state.to_act == player.seat,
        last_action = last_action(ctx, player, by_seat[player.seat], fresh),
    }
end

local function opponent_models(ctx)
    local by_seat, shown = street_events(ctx.state.log or {})
    local fresh = fresh_seats(ctx.turn.pending_events)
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

local function committed_text(ctx, player)
    local committed = player.committed or 0
    if committed <= 0 then return nil end
    return ctx.t("ui.hero.committed", { amount = ctx.fmt(committed) })
end

local function hero_model(ctx)
    local player = find_player(ctx.state, ctx.hero_seat)
    local info = ctx.roster[ctx.hero_seat] or {}
    return {
        seat = ctx.hero_seat,
        name = info.name or ctx.t("ui.hero.name"),
        cards = player.hole or {},
        stack = player.stack,
        stack_text = ctx.fmt(player.stack),
        committed = player.committed or 0,
        committed_text = committed_text(ctx, player),
        is_button = ctx.state.button == ctx.hero_seat,
        to_act = ctx.state.to_act == ctx.hero_seat,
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

local function action_buttons(ctx, hero)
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

local function labels_model(ctx)
    return {
        pot = ctx.t("ui.pot"), menu = ctx.t("ui.header.menu"),
        back = ctx.t("ui.action.back"),
    }
end

function presenter.table_model(session, state, settings, turn)
    local ctx = context(session, state, settings, turn)
    local hero = hero_model(ctx)
    local pot, pot_text = pot_model(ctx)
    return {
        header = header_model(ctx),
        seats = opponent_models(ctx),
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
