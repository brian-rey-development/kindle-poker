local state = require("poker/core/engine/state")

local trap = {}

local TRAP_EDGE, TRAP_SHARE = 0.80, 0.40
local SLOW_EDGE = 0.55
local EARLY_STREETS = { [state.FLOP] = true, [state.TURN] = true }
local MADE_HANDS = {
    two_pair = true, trips = true, straight = true, flush = true, full_house = true, quads = true,
    straight_flush = true,
}
local RIVER_PUNISH = 0.50

local function slowplays(ctx, spot)
    return EARLY_STREETS[ctx.view.street] and MADE_HANDS[spot.made] and spot.edge >= SLOW_EDGE
end

-- Chance of holding back a strong hand instead of betting or raising it. The base term grows with
-- passivity, and slowplay adds a deliberate delay on the flop and turn only.
function trap.chance(ctx, spot)
    local profile = ctx.profile
    local base = spot.edge >= TRAP_EDGE and TRAP_SHARE * (1 - profile.aggression) or 0
    local slow = slowplays(ctx, spot) and profile.slowplay or 0
    return 1 - (1 - base) * (1 - slow)
end

-- A slowplayer who held back earlier springs the trap on the river, so a raise there reads as strength.
function trap.river_punish(ctx)
    return ctx.view.street == state.RIVER and RIVER_PUNISH * ctx.profile.slowplay or 0
end

return trap
