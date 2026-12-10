local action_kinds = require("poker/core/engine/action_kinds")
local cards = require("poker/core/cards")
local cash = require("poker/modes/cash")
local clock = require("poker/core/clock")
local driver = require("poker/play/driver")
local event_types = require("poker/core/engine/event_types")
local library = require("poker/ai/library")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local state = require("poker/core/engine/state")
local random_play = require("support/random_play")

random_play.install_evaluator()

local HANDS = 600
local SEATS = 6
local SEED = 7
local MAX_RAISED_SHARE = 0.66

local function roster_from(pool, generator)
    local order = {}
    for index = 1, #pool do order[index] = index end
    order = cards.shuffle(order, generator)
    local roster = {}
    for seat = 1, SEATS do
        local character = pool[order[seat]]
        roster[seat] = { seat = seat, name = character.name, profile_id = character.profile_id,
            difficulty = character.difficulty, character_id = character.id }
    end
    return roster
end

local function is_opponent_raise(event)
    return event.type == event_types.ACTED and event.seat ~= session.HUMAN_SEAT
        and action_kinds.AGGRESSIVE[event.action] == true
end

-- Plays one hand up to the flop and says whether anyone but the hero's seat raised.
local function raised_before_flop(s, deps)
    local raised = false
    while session.current_hand(s).to_act and session.current_hand(s).street == state.PREFLOP do
        local events
        s, events = driver.bot_turn(s, deps)
        for _, event in ipairs(events) do raised = raised or is_opponent_raise(event) end
    end
    return raised
end

describe("the first table", function()
    it("lets the player see a pot nobody raised in at least one hand of three", function()
        local mode = assert(cash.config({ seats = SEATS, small_blind = 10, big_blind = 25, starting_stack = 2500 }))
        local pool, generator = library.for_venue("home_game"), rng.new(SEED)
        local deps, raised = { clock = clock.stepping(), budget_ms = 8 }, 0
        for hand = 1, HANDS do
            local table_session = assert(session.new(mode, roster_from(pool, generator), hand))
            local started = assert(session.start_hand(table_session))
            raised = raised + (raised_before_flop(started, deps) and 1 or 0)
        end
        assert.is_true(raised / HANDS < MAX_RAISED_SHARE, "opponents raised in " .. raised .. " of " .. HANDS)
    end)
end)
