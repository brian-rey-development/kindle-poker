local action_kinds = require("poker/core/engine/action_kinds")
local actions = require("poker/ui/presenter/actions")
local util = require("poker/core/util")

local sizing = {}

local CALL, BET, RAISE, ALL_IN = action_kinds.CALL, action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local SIZE_PRESETS = {
    { id = "half", numerator = 1, denominator = 2, key = "ui.size.half" },
    { id = "two_thirds", numerator = 2, denominator = 3, key = "ui.size.two_thirds" },
    { id = "pot", numerator = 1, denominator = 1, key = "ui.size.pot" },
}
local DEFAULT_PRESET = "two_thirds"
local MIN_GRANULARITY = 1

local function granularity(state)
    return math.max((state.config and state.config.small_blind) or MIN_GRANULARITY, MIN_GRANULARITY)
end

local function snap(value, unit)
    return util.round(value / unit) * unit
end

local function preset_total(ctx, preset, range, hero)
    local legal = ctx.turn.legal
    local to_call = legal[CALL] and actions.chips_to_add(legal, hero) or 0
    local raw = ctx.state.current_bet + (ctx.pot_total + to_call) * preset.numerator / preset.denominator
    return util.clamp(snap(raw, granularity(ctx.state)), range.min, range.max)
end

local function sizing_options(ctx, range, hero)
    local all_in = ctx.turn.legal[ALL_IN] or range.max
    local out, seen = {}, {}
    for _, preset in ipairs(SIZE_PRESETS) do
        local total = preset_total(ctx, preset, range, hero)
        if total < all_in and not seen[total] then
            seen[total] = true
            out[#out + 1] = { id = preset.id, total = total, label = ctx.t(preset.key), detail = ctx.fmt(total) }
        end
    end
    out[#out + 1] = { id = ALL_IN, total = all_in, label = actions.label(ctx, ALL_IN), detail = ctx.fmt(all_in),
        all_in = true }
    return out
end

local function default_total(options, range)
    for _, option in ipairs(options) do
        if option.id == DEFAULT_PRESET then return option.total end
    end
    return options[1] and options[1].total or range.min
end

local function all_in_total(ctx, all_in)
    return { total = all_in, all_in = true, action = { type = ALL_IN }, label = ctx.t("ui.sizing.all_in"),
        detail = ctx.fmt(all_in), confirm = actions.all_in_confirm(ctx, all_in) }
end

local function describe_total(ctx, kind, range, all_in)
    return function(total)
        local value = util.clamp(total, range.min, range.max)
        if value >= all_in then return all_in_total(ctx, all_in) end
        return { total = value, all_in = false, action = { type = kind, amount = value },
            label = ctx.t(kind == BET and "ui.sizing.bet" or "ui.sizing.raise_to"), detail = ctx.fmt(value) }
    end
end

function sizing.model(ctx, hero)
    local legal = ctx.turn.legal
    if not (legal and hero.to_act) or ctx.over then return nil end
    local range = legal[RAISE] or legal[BET]
    if not range then return nil end
    local kind = legal[RAISE] and RAISE or BET
    local all_in = legal[ALL_IN] or range.max
    local options = sizing_options(ctx, range, hero)
    return {
        kind = kind, min = range.min, max = range.max, step = ctx.state.config.big_blind,
        options = options, default = default_total(options, range),
        describe = describe_total(ctx, kind, range, all_in),
    }
end

return sizing
