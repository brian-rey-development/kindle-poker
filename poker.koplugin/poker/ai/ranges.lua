local combos = require("poker/core/combos")
local facts = require("poker/ai/facts")
local preflop = require("poker/ai/preflop")
local profiles = require("poker/ai/profiles")
local strength = require("poker/ai/strength")

local ranges = {}

local DECK_SIZE = 52
local BOARD_SIZE = { flop = 3, turn = 4, river = 5 }
local PREFLOP_KIND = { bet = "raise", raise = "raise", call = "call", check = "check" }

local WEIGHT_FLOOR = 0.03
local BET_LOW, BET_SIZE_SHIFT, BET_RAISE_SHIFT, BET_SPAN = 0.42, 0.10, 0.06, 0.25
local MAX_FRACTION_SHIFT = 1.5
local CALL_LOW, CALL_SIZE_SHIFT, CALL_DOWN_SHIFT, CALL_SPAN = 0.30, 0.12, 0.15, 0.25
local MONSTER_START, MONSTER_RAISE_SHARE = 0.90, 0.5
local DRAW_SCALE, CALL_DRAW_SHARE, AIR_CALL_SHARE = 3.0, 0.9, 0.15
local BLUFF_SHARE, CBET_BLUFF_SHARE = 0.6, 0.5
local TRAP_START, TRAP_END, TRAP_SHARE = 0.70, 0.95, 0.6

local function ramp(x, low, high)
    if x <= low then
        return 0
    end
    return x >= high and 1 or (x - low) / (high - low)
end

local function semi_bluff(profile, draw)
    return profile.aggression * math.min(1, draw * DRAW_SCALE)
end

local function bet_factor(profile, action, spot, pct, draw)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = BET_LOW + BET_SIZE_SHIFT * size + BET_RAISE_SHIFT * action.raises_before
    local air = profile.bluff * BLUFF_SHARE
    if spot.cbet then
        air = math.max(air, profile.cbet * CBET_BLUFF_SHARE)
    end
    return math.max(ramp(pct, low, low + BET_SPAN), semi_bluff(profile, draw), air)
end

local function call_factor(profile, action, _, pct, draw)
    local size = math.min(action.frac, MAX_FRACTION_SHIFT)
    local low = CALL_LOW + CALL_SIZE_SHIFT * size - CALL_DOWN_SHIFT * profile.call_down
    local value = ramp(pct, low, low + CALL_SPAN)
    value = value * (1 - MONSTER_RAISE_SHARE * profile.aggression * ramp(pct, MONSTER_START, 1))
    local chasing = math.min(1, draw * DRAW_SCALE) * CALL_DRAW_SHARE
    return math.max(value, chasing, profile.call_down * AIR_CALL_SHARE)
end

local function check_factor(profile, _, _, pct)
    return 1 - TRAP_SHARE * profile.aggression * ramp(pct, TRAP_START, TRAP_END)
end

local FACTORS = { bet = bet_factor, raise = bet_factor, call = call_factor, check = check_factor }

local function copy_weights(source)
    local out = {}
    for index = 1, combos.COUNT do
        out[index] = source[index]
    end
    return out
end

local function last_preflop_action(actions)
    local last
    for _, action in ipairs(actions or {}) do
        if action.street == "preflop" and PREFLOP_KIND[action.kind] then
            last = action
        end
    end
    return last
end

local function preflop_prior(view, info, profile, scan)
    local last = last_preflop_action(scan.by_seat[info.seat])
    local low, high = 0, 1
    if last then
        local price_bb = last.added / view.blinds.big
        low, high = preflop.band(profile, info.position, facts.seated_count(view), PREFLOP_KIND[last.kind],
            last.raises_before, price_bb)
    end
    return copy_weights(preflop.combo_weights(low, high))
end

local function narrow(weights, profile, action, spot, strengths)
    local factor = FACTORS[action.kind]
    if not factor then
        return
    end
    local pct, draw = strengths.pct, strengths.draw
    for index = 1, combos.COUNT do
        local weight = weights[index]
        if weight and pct[index] then
            local scaled = weight * factor(profile, action, spot, pct[index], draw[index] or 0)
            weights[index] = math.max(scaled, weight * WEIGHT_FLOOR)
        else
            weights[index] = nil
        end
    end
end

local function narrow_postflop(weights, view, seat, profile, scan)
    for _, action in ipairs(scan.by_seat[seat] or {}) do
        local size = BOARD_SIZE[action.street]
        if size and #view.board >= size then
            local spot = { cbet = scan.pf_aggressor == seat and action.street == "flop"
                and action.raises_before == 0 and action.kind == "bet" }
            narrow(weights, profile, action, spot, strength.for_board({ unpack(view.board, 1, size) }))
        end
    end
end

local function remove_card(weights, card)
    for other = 0, DECK_SIZE - 1 do
        if other ~= card then
            weights[combos.index(card, other)] = nil
        end
    end
end

local function remove_dead(weights, view)
    for _, card in ipairs(view.hole) do
        remove_card(weights, card)
    end
    for _, card in ipairs(view.board) do
        remove_card(weights, card)
    end
end

-- Weights run from 0 to 1 and are not normalised, so a smaller sum means a narrower range.
-- `scan` is the result of facts.scan(view) and is only passed to avoid scanning once per opponent.
function ranges.estimate(view, seat, scan)
    scan = scan or facts.scan(view)
    local info = view.seats[seat]
    local profile = profiles.get(info.profile_id) or profiles.unknown()
    local weights = preflop_prior(view, info, profile, scan)
    narrow_postflop(weights, view, seat, profile, scan)
    remove_dead(weights, view)
    return weights
end

return ranges
