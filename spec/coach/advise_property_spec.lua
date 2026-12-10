local env = require("support/coach_env")
local random_play = require("support/random_play")
local reducer = require("poker/core/engine/reducer")
local rng = require("poker/core/rng")
local state = require("poker/core/engine/state")
local view_of = require("poker/core/engine/view")
local action_kinds = require("poker/core/engine/action_kinds")
local FOLD, CHECK = action_kinds.FOLD, action_kinds.CHECK

random_play.install_evaluator()

local SCENARIOS = 40
local DECISIONS_PER_HAND = 3
local BUDGET_MS = 12
local SEED = 11

local function roster_for(st)
    local roster = {}
    for seat = 1, #st.players do
        roster[seat] = { seat = seat, name = "Bot " .. seat, profile_id = "tag" }
    end
    return roster
end

local function new_hand(generator)
    local scenario = random_play.scenario(generator)
    return state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, 1)
end

describe("coach.advise", function()
    local analyze = env.load_analyze()

    it("always recommends an action the engine accepts and never folds a free check", function()
        local generator, clock = rng.new(SEED), env.fake_clock(1)
        for _ = 1, SCENARIOS do
            local st = new_hand(generator)
            local roster = roster_for(st)
            for _ = 1, DECISIONS_PER_HAND do
                if reducer.is_over(st) then
                    break
                end
                local view = view_of.for_seat(st, st.to_act, roster)
                local advice = assert(analyze.advise(view, generator, clock, BUDGET_MS))
                local applied = reducer.apply(st, st.to_act, advice.recommended)
                assert.is_truthy(applied, "illegal advice " .. tostring(advice.recommended.type))
                assert.is_false(view.legal[CHECK] and advice.recommended.type == FOLD)
                st = applied
            end
        end
    end)
end)
