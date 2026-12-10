local calendar = require("poker/career/calendar")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local migrate = {}

local FROM_VERSION = 1

-- The first ladder had eight places. Each one lives on under the name of its closest successor.
local RENAMED = {
    bar = "home_game", club = "westbury_arms", casino_1_2 = "central_club", torneo_casino = "casino_championship",
    casino_2_5 = "kingsway_casino", torneo_regional = "european_open", privada = "westbourne_private",
    mesa_alta = "mayfair_private",
}

local function renamed(id)
    local current = RENAMED[id] or id
    return venues.get(current) and current or nil
end

local function carried_unlocks(old)
    local out = {}
    for id, open in pairs(old or {}) do
        local current = open and renamed(id)
        if current then
            out[current] = true
        end
    end
    return out
end

local function kept_trophies(old)
    local out = {}
    for _, trophy in ipairs(old or {}) do
        local id = renamed(trophy.venue_id)
        if id then
            out[#out + 1] = { venue_id = id, hand_number = trophy.hand_number }
        end
    end
    return out
end

-- A table of the old ladder cannot go on, so what was on it goes back to the bankroll.
local function refund_of(seated)
    if not seated then
        return 0
    end
    return seated.kind == "cash" and seated.chips or seated.buy_in
end

local function upgraded_career(old)
    local fresh = state.new(old.seed)
    local carried = state.with(state.without(old, "started_at"), {
        version = state.VERSION, bankroll = old.bankroll + refund_of(old.seated), day = calendar.FIRST_DAY,
        reputation = 0, invitations = {}, news = {}, results = {}, trophies = kept_trophies(old.trophies),
    })
    local unlocked = state.unlocked_at(carried, math.max(carried.peak_bankroll, carried.bankroll))
    for id in pairs(carried_unlocks(old.unlocked_venues)) do
        unlocked[id] = true
    end
    carried.unlocked_venues, carried.seated = unlocked, nil
    return state.with(fresh, carried)
end

local function kept_last_session(last)
    local id = last and renamed(last.venue_id)
    return id and state.with(last, { venue_id = id }) or nil
end

function migrate.career_doc(doc)
    if doc.version ~= FROM_VERSION then
        return doc
    end
    return {
        career = upgraded_career(doc.career), runs = doc.runs, last_session = kept_last_session(doc.last_session),
    }
end

return migrate
