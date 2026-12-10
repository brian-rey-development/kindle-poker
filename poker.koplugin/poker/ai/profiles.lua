local profiles = {}

-- The first nine are the classic frequency stats. The rest are optional behaviours that default to zero, so a
-- profile only mentions the ones that define it. limp is the share of raising hands played as a call in an
-- unraised pot, slowplay the share of strong made hands held back on the flop and turn, splash the share of
-- weak hands thrown into a big bet, reads how closely it narrows opponents' ranges whatever the difficulty
-- and balance how far its bluffs, sizes and three-bets follow a balanced mix.
local FIELDS = {
    "vpip", "pfr", "three_bet", "aggression", "bluff", "cbet", "call_down", "fold_to_pressure", "tilt",
    "limp", "slowplay", "splash", "reads", "balance",
}
local ORDER = { "rock", "tag", "lag", "station", "maniac", "nit", "whale", "trapper", "tilter", "pro" }

local RAW = {
    rock = {
        vpip = 0.125, pfr = 0.10, three_bet = 0.03, aggression = 0.35, bluff = 0.05,
        cbet = 0.45, call_down = 0.30, fold_to_pressure = 0.70, tilt = 0.10,
    },
    tag = {
        vpip = 0.22, pfr = 0.18, three_bet = 0.07, aggression = 0.60, bluff = 0.20,
        cbet = 0.65, call_down = 0.35, fold_to_pressure = 0.50, tilt = 0.15,
    },
    lag = {
        vpip = 0.34, pfr = 0.26, three_bet = 0.12, aggression = 0.80, bluff = 0.40,
        cbet = 0.75, call_down = 0.45, fold_to_pressure = 0.35, tilt = 0.35,
    },
    station = {
        vpip = 0.47, pfr = 0.095, three_bet = 0.02, aggression = 0.12, bluff = 0.03,
        cbet = 0.25, call_down = 0.97, fold_to_pressure = 0.08, tilt = 0.20, limp = 0.25,
    },
    maniac = {
        vpip = 0.60, pfr = 0.34, three_bet = 0.22, aggression = 0.95, bluff = 0.50,
        cbet = 0.90, call_down = 0.60, fold_to_pressure = 0.10, tilt = 0.50,
    },
    nit = {
        vpip = 0.075, pfr = 0.062, three_bet = 0.02, aggression = 0.40, bluff = 0.01,
        cbet = 0.45, call_down = 0.10, fold_to_pressure = 0.92, tilt = 0.05,
    },
    whale = {
        vpip = 0.56, pfr = 0.065, three_bet = 0.02, aggression = 0.12, bluff = 0.03,
        cbet = 0.15, call_down = 0.95, fold_to_pressure = 0.08, tilt = 0.15, limp = 0.35, splash = 0.12,
    },
    trapper = {
        vpip = 0.20, pfr = 0.12, three_bet = 0.05, aggression = 0.45, bluff = 0.05,
        cbet = 0.25, call_down = 0.45, fold_to_pressure = 0.45, tilt = 0.10, slowplay = 0.80,
    },
    tilter = {
        vpip = 0.22, pfr = 0.18, three_bet = 0.07, aggression = 0.60, bluff = 0.20,
        cbet = 0.65, call_down = 0.35, fold_to_pressure = 0.50, tilt = 0.90,
    },
    pro = {
        vpip = 0.225, pfr = 0.185, three_bet = 0.08, aggression = 0.62, bluff = 0.20,
        cbet = 0.62, call_down = 0.37, fold_to_pressure = 0.48, tilt = 0.05, reads = 1, balance = 1,
    },
}

-- How common each profile is among the people a player meets, which the coach uses for a seat it knows nothing about.
local POPULATION = {
    rock = 10, tag = 14, lag = 9, station = 16, maniac = 5, nit = 6, whale = 10, trapper = 8, tilter = 10, pro = 4,
}

-- What a seat with full heat and full susceptibility adds to each field. A hot player stops folding, stops
-- limping and starts pushing.
local TILT_SHIFT = {
    vpip = 0.30, pfr = 0.24, three_bet = 0.12, aggression = 0.25, bluff = 0.30, cbet = 0.20,
    call_down = 0.10, fold_to_pressure = -0.30, limp = -0.20,
}

local BASE = {}

local function clamp01(value)
    return math.min(1, math.max(0, value))
end

local function complete(id, raw)
    local profile = { id = id }
    for _, field in ipairs(FIELDS) do
        profile[field] = raw[field] or 0
    end
    return profile
end

local function population_average()
    local total, average = 0, { id = "unknown" }
    for _, id in ipairs(ORDER) do
        total = total + POPULATION[id]
    end
    for _, field in ipairs(FIELDS) do
        average[field] = 0
        for _, id in ipairs(ORDER) do
            average[field] = average[field] + BASE[id][field] * POPULATION[id] / total
        end
    end
    return average
end

for _, id in ipairs(ORDER) do
    BASE[id] = complete(id, RAW[id])
end

-- Stand-in for seats without a profile, such as the human, so range estimates always have a prior.
local UNKNOWN = population_average()

function profiles.get(id)
    return BASE[id]
end

function profiles.unknown()
    return UNKNOWN
end

function profiles.ids()
    return { unpack(ORDER) }
end

function profiles.fields()
    return { unpack(FIELDS) }
end

function profiles.list()
    local out = {}
    for i, id in ipairs(ORDER) do
        out[i] = BASE[id]
    end
    return out
end

function profiles.apply(profile, tweaks)
    local out = { id = profile.id }
    for _, field in ipairs(FIELDS) do
        out[field] = clamp01(profile[field] + (tweaks and tweaks[field] or 0))
    end
    out.pfr = math.min(out.pfr, out.vpip)
    return out
end

-- The profile as it plays while hot, where heat is the seat's mood from 0 to 1 and the profile's own tilt says
-- how much of it shows. A seat with no heat keeps its profile untouched.
function profiles.tilted(profile, heat)
    local strength = heat * profile.tilt
    if strength <= 0 then
        return profile
    end
    local tweaks = {}
    for field, shift in pairs(TILT_SHIFT) do
        tweaks[field] = shift * strength
    end
    return profiles.apply(profile, tweaks)
end

return profiles
