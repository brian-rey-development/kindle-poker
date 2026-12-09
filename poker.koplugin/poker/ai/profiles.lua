local profiles = {}

local FIELDS = {
    "vpip", "pfr", "three_bet", "aggression", "bluff", "cbet", "call_down", "fold_to_pressure", "tilt",
}
local ORDER = { "rock", "tag", "lag", "station", "maniac" }

local BASE = {
    rock = {
        id = "rock", vpip = 0.145, pfr = 0.11, three_bet = 0.03, aggression = 0.35, bluff = 0.05,
        cbet = 0.45, call_down = 0.30, fold_to_pressure = 0.70, tilt = 0.10,
    },
    tag = {
        id = "tag", vpip = 0.22, pfr = 0.18, three_bet = 0.07, aggression = 0.60, bluff = 0.20,
        cbet = 0.65, call_down = 0.35, fold_to_pressure = 0.50, tilt = 0.15,
    },
    lag = {
        id = "lag", vpip = 0.34, pfr = 0.26, three_bet = 0.12, aggression = 0.80, bluff = 0.40,
        cbet = 0.75, call_down = 0.45, fold_to_pressure = 0.35, tilt = 0.35,
    },
    station = {
        id = "station", vpip = 0.45, pfr = 0.08, three_bet = 0.02, aggression = 0.15, bluff = 0.03,
        cbet = 0.25, call_down = 0.90, fold_to_pressure = 0.15, tilt = 0.20,
    },
    maniac = {
        id = "maniac", vpip = 0.60, pfr = 0.40, three_bet = 0.22, aggression = 0.95, bluff = 0.65,
        cbet = 0.90, call_down = 0.60, fold_to_pressure = 0.10, tilt = 0.50,
    },
}

-- Stand-in for seats without a profile, such as the human, so range estimates always have a prior.
local UNKNOWN = {
    id = "unknown", vpip = 0.30, pfr = 0.15, three_bet = 0.06, aggression = 0.50, bluff = 0.20,
    cbet = 0.55, call_down = 0.50, fold_to_pressure = 0.40, tilt = 0.20,
}

local function clamp01(value)
    return math.min(1, math.max(0, value))
end

function profiles.get(id)
    return BASE[id]
end

function profiles.unknown()
    return UNKNOWN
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
    return out
end

return profiles
