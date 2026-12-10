local access = require("poker/career/access")
local calendar = require("poker/career/calendar")
local venues = require("poker/career/venues")

local state = {}

local VERSION = 2
local STARTING_BANKROLL = 20000

state.VERSION = VERSION

function state.with(current, changes)
    local out = {}
    for k, v in pairs(current) do
        out[k] = v
    end
    for k, v in pairs(changes) do
        out[k] = v
    end
    return out
end

function state.without(current, key)
    local out = {}
    for k, v in pairs(current) do
        if k ~= key then
            out[k] = v
        end
    end
    return out
end

function state.appended(list, item, limit)
    local out = {}
    for index, value in ipairs(list) do
        out[index] = value
    end
    out[#out + 1] = item
    while limit and #out > limit do
        table.remove(out, 1)
    end
    return out
end

function state.unlocked_at(current, worth)
    local unlocked = {}
    for _, venue in ipairs(venues.all()) do
        unlocked[venue.id] = access.is_open(current, venue, worth)
    end
    return unlocked
end

function state.new(seed, stamp)
    local fresh = {
        version = VERSION,
        id = "career-" .. tostring(seed) .. (stamp and "-" .. tostring(stamp) or ""),
        seed = seed,
        bankroll = STARTING_BANKROLL,
        peak_bankroll = STARTING_BANKROLL,
        hands = 0,
        biggest_pot = 0,
        met = {},
        trophies = {},
        busted_by = {},
        over = false,
        day = calendar.FIRST_DAY,
        reputation = 0,
        invitations = {},
        news = {},
        results = {},
    }
    fresh.unlocked_venues = state.unlocked_at(fresh, STARTING_BANKROLL)
    return fresh
end

-- Chips on a cash table are still the player's money. Tournament chips are not, because the
-- buy-in already left the bankroll and only a prize brings money back.
function state.worth(current)
    local seated = current.seated
    if seated and seated.kind == "cash" then
        return current.bankroll + seated.chips
    end
    return current.bankroll
end

function state.raise_peak(current)
    return state.with(current, { peak_bankroll = math.max(current.peak_bankroll, state.worth(current)) })
end

return state
