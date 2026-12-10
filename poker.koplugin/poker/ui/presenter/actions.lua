local action_kinds = require("poker/core/engine/action_kinds")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local actions = {}

local ACTION_KEY = "ui.action."
local NEXT_HAND = "next"
local IDLE = "idle"
local FREE_FOLD = "free_fold"
local SLOT_OF = { [FOLD] = 1, [CHECK] = 2, [CALL] = 2, [NEXT_HAND] = 2, [BET] = 3, [RAISE] = 3, [ALL_IN] = 3 }
local SLOT_COUNT = 3
local FOLD_SLOT, CALL_SLOT = SLOT_OF[FOLD], SLOT_OF[CALL]

actions.NEXT_HAND = NEXT_HAND

function actions.label(ctx, kind)
    return ctx.t(ACTION_KEY .. kind)
end

function actions.all_in_confirm(ctx, amount)
    return { kind = ALL_IN, prompt = ctx.t("ui.confirm.all_in", { amount = ctx.fmt(amount) }),
        accept = actions.label(ctx, ALL_IN) }
end

function actions.chips_to_add(legal, hero)
    return math.min(legal[CALL] - hero.committed, hero.stack)
end

local function call_button(ctx, legal, hero)
    local added = actions.chips_to_add(legal, hero)
    local button = {
        id = CALL, label = actions.label(ctx, CALL), detail = ctx.fmt(added), primary = true, action = { type = CALL },
    }
    if added >= hero.stack then
        button.confirm = { kind = ALL_IN, prompt = ctx.t("ui.confirm.all_in_call", { amount = ctx.fmt(added) }),
            accept = actions.label(ctx, CALL) }
    end
    return button
end

local function check_button(ctx)
    return { id = CHECK, label = actions.label(ctx, CHECK), primary = true, action = { type = CHECK } }
end

local function fold_button(ctx, legal)
    local button = { id = FOLD, label = actions.label(ctx, FOLD), action = { type = FOLD } }
    if legal[CHECK] then
        button.confirm = { kind = FREE_FOLD, prompt = ctx.t("ui.confirm.free_fold"), accept = actions.label(ctx, FOLD) }
    end
    return button
end

local function sizing_button(ctx, legal)
    local kind = legal[BET] and BET or RAISE
    return { id = kind, label = actions.label(ctx, kind), opens_sizing = true }
end

local function all_in_button(ctx, legal)
    return {
        id = ALL_IN, label = actions.label(ctx, ALL_IN), detail = ctx.fmt(legal[ALL_IN]), action = { type = ALL_IN },
        confirm = actions.all_in_confirm(ctx, legal[ALL_IN]),
    }
end

local function covers_call_all_in(legal, hero)
    return legal[CALL] ~= nil and actions.chips_to_add(legal, hero) >= hero.stack
end

local function next_hand_buttons(ctx)
    local key = ctx.turn.session_over and "ui.action.finish" or "ui.action.next_hand"
    return { { id = NEXT_HAND, label = ctx.t(key), primary = true } }
end

local function passive_button(ctx, legal, hero)
    if legal[CHECK] then return check_button(ctx) end
    if legal[CALL] then return call_button(ctx, legal, hero) end
    return nil
end

local function legal_buttons(ctx, hero)
    local legal = ctx.turn.legal
    if ctx.over then return next_hand_buttons(ctx) end
    if not (legal and hero.to_act) then return {} end
    local out = { fold_button(ctx, legal) }
    out[#out + 1] = passive_button(ctx, legal, hero)
    if legal[RAISE] or legal[BET] then
        out[#out + 1] = sizing_button(ctx, legal)
    elseif legal[ALL_IN] and not covers_call_all_in(legal, hero) then
        out[#out + 1] = all_in_button(ctx, legal)
    end
    return out
end

local function idle_kind(ctx, hero, slot)
    local current_bet = ctx.state.current_bet or 0
    if slot == FOLD_SLOT then return FOLD end
    if slot == CALL_SLOT then return current_bet > hero.committed and CALL or CHECK end
    return current_bet > 0 and RAISE or BET
end

local function idle_button(ctx, hero, slot)
    local label = actions.label(ctx, idle_kind(ctx, hero, slot))
    return { id = IDLE, slot = slot, label = label, primary = slot == CALL_SLOT, disabled = true }
end

function actions.buttons(ctx, hero)
    local filled = {}
    for _, button in ipairs(legal_buttons(ctx, hero)) do filled[SLOT_OF[button.id]] = button end
    local out = {}
    for slot = 1, SLOT_COUNT do
        out[slot] = filled[slot] or idle_button(ctx, hero, slot)
        out[slot].slot = slot
    end
    return out
end

return actions
