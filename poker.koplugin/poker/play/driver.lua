local actions = require("poker/core/engine/actions")
local decide = require("poker/ai/decide")
local intent = require("poker/ai/intent")
local library = require("poker/ai/library")
local profiles = require("poker/ai/profiles")
local reducer = require("poker/core/engine/reducer")
local session = require("poker/core/engine/session")
local view = require("poker/core/engine/view")

local driver = {}

local HUMAN_SEAT = 1
local DEFAULT_BUDGET_MS = 25
local TOTAL_BUDGET_FACTOR = 3
local MIN_BUDGET_MS = 2
local FALLBACK_PROFILE = "tag"
local FALLBACK_LEVEL = "normal"
local STEP_MS = 1

-- Used when the caller passes no clock, so equity runs are bounded by their sample cap and stay reproducible.
local function stepping_clock()
    local now = 0
    return {
        now_ms = function()
            now = now + STEP_MS
            return now
        end,
    }
end

local function roster_of(s)
    local roster = {}
    for _, entry in ipairs(s.seats) do
        if entry.info then
            roster[#roster + 1] = entry.info
        end
    end
    return roster
end

local function brain_of(info)
    local character = info.character_id and library.get(info.character_id)
    local profile = character and library.profile_for(character)
        or profiles.get(info.profile_id)
        or profiles.get(FALLBACK_PROFILE)
    return profile, info.difficulty or character and character.difficulty or FALLBACK_LEVEL
end

local function apply_or_fallback(hand, seat, action)
    local next_hand, events = reducer.apply(hand, seat, action)
    if next_hand then
        return next_hand, events
    end
    return assert(reducer.apply(hand, seat, intent.safe(actions.legal(hand))))
end

local function decision_action(decision)
    local action = decision.action
    return { type = action.type, amount = action.amount, reason = decision.reason }
end

local function bot_decision(s, hand, seat, generator, clock, budget_ms)
    local profile, level = brain_of(s.seats[seat].info)
    profile = profiles.tilted(profile, session.mood(s, seat))
    local seat_view = view.for_seat(hand, seat, roster_of(s))
    return decide.decide(seat_view, profile, level, generator, clock, budget_ms)
end

local function settings_of(deps)
    deps = deps or {}
    local budget = deps.budget_ms or DEFAULT_BUDGET_MS
    return deps.clock or stepping_clock(), budget
end

-- Plays the seat whose turn it is, whoever it is, and returns the new session and the events it caused.
function driver.bot_turn(s, deps, budget_ms)
    local clock, budget = settings_of(deps)
    local hand = session.current_hand(s)
    local seat = hand.to_act
    local generator = session.rng(s, "bots")
    local decision = bot_decision(s, hand, seat, generator, clock, budget_ms or budget)
    local next_hand, events = apply_or_fallback(hand, seat, decision_action(decision))
    return session.with_rng(session.with_hand(s, next_hand), "bots", generator), events
end

local function bot_to_act(s)
    local hand = session.current_hand(s)
    return hand ~= nil and hand.to_act ~= nil and hand.to_act ~= HUMAN_SEAT
end

local function remaining_budget(budget, started, clock)
    local spent = clock.now_ms() - started
    return math.max(MIN_BUDGET_MS, math.min(budget, budget * TOTAL_BUDGET_FACTOR - spent))
end

function driver.advance(s, deps)
    local clock, budget = settings_of(deps)
    local shared = { clock = clock, budget_ms = budget }
    local started, events = clock.now_ms(), {}
    while bot_to_act(s) do
        local new_events
        s, new_events = driver.bot_turn(s, shared, remaining_budget(budget, started, clock))
        for _, event in ipairs(new_events) do
            events[#events + 1] = event
        end
    end
    return s, events
end

function driver.human_act(s, action)
    local hand = session.current_hand(s)
    if not hand then
        return nil, { code = "no_hand" }
    end
    local next_hand, events = reducer.apply(hand, HUMAN_SEAT, action)
    if not next_hand then
        return nil, events
    end
    return session.with_hand(s, next_hand), events
end

return driver
