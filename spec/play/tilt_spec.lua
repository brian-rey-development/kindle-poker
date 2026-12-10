local driver = require("poker/play/driver")
local moods = require("support/moods")
local play_env = require("support/play_env")
local session = require("poker/core/engine/session")

local TRIALS = 250
local MIN_GAP = 0.15
local VOLUNTARY = { call = true, raise = true, bet = true, all_in = true }
local VICTIM = moods.VICTIM

local function calm(s)
    local snapshot = session.snapshot(s)
    snapshot.moods = {}
    return assert(session.restore(snapshot))
end

-- The first thing the tilter does in a freshly dealt hand, or nil when the hand ends before it acts.
local function first_action(s)
    s = assert(session.start_hand(s))
    while session.current_hand(s).to_act do
        local acting = session.current_hand(s).to_act
        local events
        s, events = driver.bot_turn(s, play_env.bot_deps())
        if acting == VICTIM then
            return events[1].action
        end
    end
end

local function actions_over_deals(make)
    local seen = {}
    for seed = 1, TRIALS do
        seen[seed] = first_action(make(moods.lost_big_pot(moods.new_session({ seed = seed }))))
    end
    return seen
end

local function voluntary_share(seen)
    local entered, total = 0, 0
    for _, action in pairs(seen) do
        total = total + 1
        entered = entered + (VOLUNTARY[action] and 1 or 0)
    end
    return entered / total
end

local function cooled(s)
    local _, after = moods.hands_until_calm(s)
    return after
end

describe("a tilter after a big loss", function()
    local hot = actions_over_deals(function(s) return s end)
    local baseline = actions_over_deals(calm)
    local recovered = actions_over_deals(cooled)

    it("plays clearly more hands than the same player calm", function()
        assert.is_true(voluntary_share(hot) > voluntary_share(baseline) + MIN_GAP,
            voluntary_share(hot) .. " vs " .. voluntary_share(baseline))
    end)

    it("plays exactly as it did before once the mood has cooled", function()
        assert.are.same(baseline, recovered)
    end)
end)
