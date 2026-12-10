local action_kinds = require("poker/core/engine/action_kinds")

local BET, RAISE, CALL, CHECK = action_kinds.BET, action_kinds.RAISE, action_kinds.CALL, action_kinds.CHECK

local BET_LOW, BET_SIZE_SHIFT, BET_RAISE_SHIFT, BET_SPAN = 0.42, 0.10, 0.06, 0.25
local MAX_FRACTION_SHIFT = 1.5
local CALL_LOW, CALL_SIZE_SHIFT, CALL_DOWN_SHIFT, CALL_SPAN = 0.30, 0.12, 0.15, 0.25
local MONSTER_START, MONSTER_RAISE_SHARE = 0.90, 0.5
local DRAW_SCALE, CALL_DRAW_SHARE, AIR_CALL_SHARE = 3.0, 0.9, 0.15
local BLUFF_SHARE, CBET_BLUFF_SHARE, SPLASH_SHARE = 0.6, 0.5, 1.0
local TRAP_START, TRAP_END, TRAP_SHARE = 0.70, 0.95, 0.6

local function ramp(x, low, high)
    if x <= low then
        return 0
    end
    return x >= high and 1 or (x - low) / (high - low)
end

local function bet_params(profile, action, spot)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = BET_LOW + BET_SIZE_SHIFT * size + BET_RAISE_SHIFT * action.raises_before
    local air = math.max(profile.bluff * BLUFF_SHARE, profile.splash * SPLASH_SHARE)
    if spot.cbet then
        air = math.max(air, profile.cbet * CBET_BLUFF_SHARE)
    end
    return { low = low, high = low + BET_SPAN, aggression = profile.aggression, air = air }
end

local function bet_weight(params, pct, draw)
    return math.max(ramp(pct, params.low, params.high), params.aggression * math.min(1, draw * DRAW_SCALE),
        params.air)
end

local function call_params(profile, action)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = CALL_LOW + CALL_SIZE_SHIFT * size - CALL_DOWN_SHIFT * profile.call_down
    return {
        low = low,
        high = low + CALL_SPAN,
        air = profile.call_down * AIR_CALL_SHARE,
        raise_share = MONSTER_RAISE_SHARE * profile.aggression,
    }
end

local function call_weight(params, pct, draw)
    local value = ramp(pct, params.low, params.high) * (1 - params.raise_share * ramp(pct, MONSTER_START, 1))
    return math.max(value, math.min(1, draw * DRAW_SCALE) * CALL_DRAW_SHARE, params.air)
end

local function check_params(profile)
    return { trap = TRAP_SHARE * profile.aggression * (1 - profile.slowplay) }
end

local function check_weight(params, pct)
    return 1 - params.trap * ramp(pct, TRAP_START, TRAP_END)
end

local AGGRESSION_MODEL = { params = bet_params, weight = bet_weight }
local models = {
    [BET] = AGGRESSION_MODEL,
    [RAISE] = AGGRESSION_MODEL,
    [CALL] = { params = call_params, weight = call_weight },
    [CHECK] = { params = check_params, weight = check_weight },
}

-- How an action narrows a range, by the kind of action. params reads the profile and the action, and weight turns
-- a hand percentile into how likely that hand is to have acted this way.
return models
