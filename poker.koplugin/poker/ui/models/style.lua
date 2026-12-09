local style = {}

local SELECTIVITY = {
    { limit = 0.18, id = "very_tight" }, { limit = 0.28, id = "tight" }, { limit = 0.4, id = "loose" },
}
local WILD = "wild"
local AGGRESSIVE_FROM = 0.65
local MIXED_FROM = 0.4
local BLUFFER_FROM = 0.3
local HONEST_UNTIL = 0.08
local STICKY_FROM = 0.6
local SCARED_FROM = 0.6

local function selectivity(profile)
    for _, band in ipairs(SELECTIVITY) do
        if profile.vpip < band.limit then return band.id end
    end
    return WILD
end

local function initiative(profile)
    if profile.aggression >= AGGRESSIVE_FROM then return "aggressive" end
    if profile.aggression >= MIXED_FROM then return "mixed" end
    return "passive"
end

local function trait(profile)
    if profile.bluff >= BLUFFER_FROM then return "bluffs" end
    if profile.bluff <= HONEST_UNTIL then return "honest" end
    if profile.call_down >= STICKY_FROM then return "sticky" end
    if profile.fold_to_pressure >= SCARED_FROM then return "folds" end
    return "balanced"
end

function style.words(t, profile)
    local first = t("ui.style.line", {
        selectivity = t("ui.style.sel." .. selectivity(profile)),
        initiative = t("ui.style.init." .. initiative(profile)),
    })
    return first .. " " .. t("ui.style.trait." .. trait(profile))
end

return style
