local venues = require("poker/career/venues")

local state = {}

local VERSION = 1
local STARTING_BANKROLL = 20000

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

local function unlocked_at(bankroll)
    local unlocked = {}
    for _, venue in ipairs(venues.all()) do
        unlocked[venue.id] = venue.unlock_bankroll <= bankroll
    end
    return unlocked
end

function state.new(seed)
    return {
        version = VERSION,
        id = "career-" .. tostring(seed),
        seed = seed,
        bankroll = STARTING_BANKROLL,
        peak_bankroll = STARTING_BANKROLL,
        hands = 0,
        biggest_pot = 0,
        unlocked_venues = unlocked_at(STARTING_BANKROLL),
        met = {},
        trophies = {},
        busted_by = {},
        over = false,
    }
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

-- Venues unlock in the order of their bankroll threshold and never lock again.
function state.unlock_reached(current)
    local unlocked, events, worth = {}, {}, state.worth(current)
    for id, open in pairs(current.unlocked_venues) do
        unlocked[id] = open
    end
    for _, venue in ipairs(venues.all()) do
        if not unlocked[venue.id] and worth >= venue.unlock_bankroll then
            unlocked[venue.id] = true
            events[#events + 1] = { type = "venue_unlocked", venue_id = venue.id }
        end
    end
    return state.with(current, { unlocked_venues = unlocked }), events
end

return state
