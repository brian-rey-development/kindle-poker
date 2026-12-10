local action_kinds = require("poker/core/engine/action_kinds")
local combos = require("poker/core/combos")
local equity_table = require("poker/ai/data/preflop_equity")
local seating = require("poker/core/engine/seats")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local preflop = {}

local HEADS_UP_COLUMN = 1
local HEADS_UP = seating.HEADS_UP
local FOLD, CHECK, CALL, RAISE = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL, action_kinds.RAISE
local MAX_FRACTION = 0.95

local POSITION_SCALE = { utg = 0.70, mp = 0.85, co = 1.05, btn = 1.35, sb = 1.0, bb = 1.0 }
local HEADS_UP_SCALE = { btn = 1.7, bb = 1.0 }
local OPEN_BOOST, PLAY_BOOST = 1.65, 1.25
local FACING_RAISE_CALL = 0.75
local FOUR_BET_SHARE = 0.5
local BIG_BLIND_DEFENSE = 1.4
local FREE_PRICE_BB = 3
local PRICE_SCALE_BB = 8
local FLOOR_BASE, FLOOR_SPAN = 0.04, 0.12
local POSITION_STEEPNESS = 1.0

local TAIL_WEIGHT = 0.03
local EDGE_FUZZ = 0.04
local KEY_STEPS = 500
local KEY_STRIDE = 1000
local MAX_CACHED_BANDS = 64

local percentile = {}
local band_cache = util.memo(MAX_CACHED_BANDS)

local function build_percentiles()
    local before = 0
    for _, class in ipairs(preflop.ranked_classes(HEADS_UP_COLUMN)) do
        local size = #combos.class_combos(class)
        percentile[class] = (before + size / 2) / combos.COUNT
        before = before + size
    end
end

function preflop.class_of(hole)
    return combos.class_of(hole[1], hole[2])
end

function preflop.percentile(class)
    return percentile[class]
end

function preflop.equity(class, opponents)
    local column = util.clamp(opponents, 1, state.MAX_OPPONENTS)
    return equity_table[class][column]
end

-- Every starting class, strongest first by equity against `behind` random hands, ties by class index.
function preflop.ranked_classes(behind)
    local order = {}
    for class = 1, combos.CLASS_COUNT do
        order[class] = class
    end
    return util.sorted_copy(order, function(a, b)
        local equity_a, equity_b = preflop.equity(a, behind), preflop.equity(b, behind)
        if equity_a ~= equity_b then
            return equity_a > equity_b
        end
        return a < b
    end)
end

-- A reader leans harder on position at a full table, where it is worth the most.
local function scale_of(profile, position, players)
    if players == HEADS_UP then
        return HEADS_UP_SCALE[position] or 1
    end
    return (POSITION_SCALE[position] or 1) ^ (1 + profile.balance * POSITION_STEEPNESS)
end

local function cap(fraction)
    return math.min(MAX_FRACTION, fraction)
end

local function thresholds(profile, position, players)
    local scale = scale_of(profile, position, players)
    local open = cap(profile.pfr * scale * OPEN_BOOST)
    return {
        scale = scale,
        open = open,
        play = cap(math.max(profile.vpip * scale * PLAY_BOOST, open)),
        three_bet = cap(profile.three_bet * (1 + profile.balance * (scale - 1))),
        four_bet = profile.three_bet * FOUR_BET_SHARE,
    }
end

local function raise_limit(t, raises)
    if raises == 0 then
        return t.open
    end
    return raises == 1 and t.three_bet or t.four_bet
end

local function priced(limit, profile, price_bb)
    if price_bb <= FREE_PRICE_BB then
        return limit
    end
    local shrink = 1 / (1 + (price_bb - FREE_PRICE_BB) / PRICE_SCALE_BB)
    local floor = FLOOR_BASE + FLOOR_SPAN * profile.call_down
    return util.clamp(limit * shrink, floor, limit)
end

local function call_limit(profile, t, position, raises, price_bb)
    if raises == 0 then
        return t.play
    end
    local base = math.max(profile.three_bet, t.four_bet)
    if raises == 1 then
        base = math.max(profile.vpip * t.scale * FACING_RAISE_CALL, t.three_bet)
        base = base * (position == "bb" and BIG_BLIND_DEFENSE or 1)
    end
    return priced(cap(base), profile, price_bb)
end

-- Returns the strength band, as percentiles with 0 as the best hand, that takes `kind` when
-- `raises` raises came before and a call costs price_bb big blinds.
function preflop.band(profile, position, players, kind, raises, price_bb)
    local t = thresholds(profile, position, players)
    local raise_hi = raise_limit(t, raises)
    if kind == RAISE then
        return 0, raise_hi
    end
    if kind == CHECK then
        return raise_hi, 1
    end
    local call_hi = math.max(raise_hi, call_limit(profile, t, position, raises, price_bb))
    if raises == 0 then
        return raise_hi * (1 - profile.limp), call_hi
    end
    return raise_hi, call_hi
end

function preflop.choose(profile, position, players, raises, price_bb, strength, can_check)
    local _, raise_hi = preflop.band(profile, position, players, RAISE, raises, price_bb)
    if strength <= raise_hi then
        return RAISE
    end
    local _, call_hi = preflop.band(profile, position, players, CALL, raises, price_bb)
    if strength <= call_hi then
        return CALL
    end
    return can_check and CHECK or FOLD
end

local function band_weight(p, lo, hi)
    if p > lo and p <= hi then
        return 1
    end
    local gap = p <= lo and lo - p or p - hi
    return TAIL_WEIGHT + (1 - TAIL_WEIGHT) * math.max(0, 1 - gap / EDGE_FUZZ)
end

local function build_band(lo, hi)
    local weights = {}
    for class = 1, combos.CLASS_COUNT do
        local weight = band_weight(percentile[class], lo, hi)
        for _, index in ipairs(combos.class_combos(class)) do
            weights[index] = weight
        end
    end
    return weights
end

local function quantize(fraction)
    return util.round(fraction * KEY_STEPS)
end

-- The returned array is shared by every caller, so it must be copied before any change.
function preflop.combo_weights(lo, hi)
    local qlo, qhi = quantize(lo), quantize(hi)
    return band_cache.fetch(qlo * KEY_STRIDE + qhi, build_band, qlo / KEY_STEPS, qhi / KEY_STEPS)
end

build_percentiles()

return preflop
