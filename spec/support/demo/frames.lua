local cards = require("poker/core/cards")

local demo = {}

local HERO_SEAT = 1
local BUTTON_SEAT = 3
local CONFIG = { seats = 6, small_blind = 10, big_blind = 20, ante = 0 }
local HAND_NUMBER = 24
local ROSTER = {
    { seat = 1, name = "Vos" },
    { seat = 2, name = "Rocío Ferrante", profile_id = "rock", character_id = "ch_001" },
    { seat = 3, name = "Tomás Aguirre", profile_id = "lag", character_id = "ch_002" },
    { seat = 4, name = "Lucas Prieto", profile_id = "tag", character_id = "ch_003" },
    { seat = 5, name = "Ana Bellini", profile_id = "station", character_id = "ch_004" },
    { seat = 6, name = "Mario Vega", profile_id = "maniac", character_id = "ch_005" },
}
local START_STACKS = { 1240, 1240, 1040, 2160, 820, 1560 }
local FLOP = "As Kd 7c"
local TURN = "2h"
local PREFLOP_POT = 300
local FLOP_BET = 40
local TURN_BET = 100
local HOLES = { "Qh Qc", "9s 9d", "Jh Td", "Ac 5c", "8h 7h", "Kc 4d" }

local function cards_of(text)
    return assert(cards.parse_list(text))
end

local function acted(seat, action, to, added, stack_after)
    return { type = "acted", seat = seat, action = action, to = to, added = added, stack_after = stack_after }
end

local function player(seat, stack, committed, status)
    return {
        seat = seat, stack = stack, hole = cards_of(HOLES[seat]), status = status or "active",
        committed = committed, total_committed = committed,
    }
end

local function concat(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, item in ipairs(list) do out[#out + 1] = item end
    end
    return out
end

local preflop_log = {
    { type = "hand_started", hand_number = HAND_NUMBER, button = BUTTON_SEAT, stacks = START_STACKS, config = CONFIG },
    { type = "blind_posted", seat = 4, amount = 10, kind = "small" },
    { type = "blind_posted", seat = 5, amount = 20, kind = "big" },
    acted(6, "raise", 60, 60, 1500), acted(1, "call", 60, 60, 1180), acted(2, "fold", 0, 0, 1240),
    acted(3, "call", 60, 60, 980), acted(4, "call", 60, 50, 2100), acted(5, "call", 60, 40, 760),
}
local flop_actions = {
    acted(4, "check", 0, 0, 2100), acted(5, "check", 0, 0, 760), acted(6, "bet", FLOP_BET, FLOP_BET, 1460),
}
local flop_responses = {
    acted(3, "fold", 0, 0, 980), acted(4, "fold", 0, 0, 2100), acted(5, "call", FLOP_BET, FLOP_BET, 720),
}
local turn_actions = { acted(5, "check", 0, 0, 720), acted(6, "check", 0, 0, 1460) }
local hero_bet = acted(1, "bet", TURN_BET, TURN_BET, 1040)
local finish_actions = { hero_bet, acted(5, "fold", 0, 0, 720), acted(6, "fold", 0, 0, 1460) }
local flop_dealt = { type = "street_dealt", street = "flop", cards = cards_of(FLOP) }
local turn_dealt = { type = "street_dealt", street = "turn", cards = cards_of(TURN) }

local function new_state(street, board, players, to_act, log)
    return {
        config = CONFIG, hand_number = HAND_NUMBER, button = BUTTON_SEAT, street = street, board = board,
        deck = {}, players = players, to_act = to_act, current_bet = 0, min_raise = CONFIG.big_blind, pots = {},
        log = log,
    }
end

local function frame_facing_bet()
    local log = concat(preflop_log, { flop_dealt }, flop_actions)
    local players = { player(1, 1180, 0), player(2, 1240, 0, "folded"), player(3, 980, 0), player(4, 2100, 0),
        player(5, 760, 0), player(6, 1460, FLOP_BET) }
    local state = new_state("flop", cards_of(FLOP), players, HERO_SEAT, log)
    state.current_bet, state.pots = FLOP_BET, { { amount = PREFLOP_POT, eligible = { 1, 3, 4, 5, 6 } } }
    return {
        state = state, pending = flop_actions,
        legal = { fold = true, call = FLOP_BET, raise = { min = 2 * FLOP_BET, max = 1180 }, all_in = 1180 },
        advice = {
            equity = 0.68, pot_odds = 0.11,
            explain = { key = "ui.demo.coach_call", params = { equity = "68%", odds = "11%" } },
        },
    }
end

local function frame_waiting()
    local log = concat(preflop_log, { flop_dealt }, flop_actions, { acted(1, "call", FLOP_BET, FLOP_BET, 1140) })
    local players = { player(1, 1140, FLOP_BET), player(2, 1240, 0, "folded"), player(3, 980, 0), player(4, 2100, 0),
        player(5, 760, 0), player(6, 1460, FLOP_BET) }
    local state = new_state("flop", cards_of(FLOP), players, 3, log)
    state.current_bet, state.pots = FLOP_BET, { { amount = PREFLOP_POT, eligible = { 1, 3, 4, 5, 6 } } }
    return { state = state, pending = { log[#log] } }
end

local function frame_turn()
    local log = concat(preflop_log, { flop_dealt }, flop_actions, { acted(1, "call", FLOP_BET, FLOP_BET, 1140) },
        flop_responses, { turn_dealt }, turn_actions)
    local players = { player(1, 1140, 0), player(2, 1240, 0, "folded"), player(3, 980, 0, "folded"),
        player(4, 2100, 0, "folded"), player(5, 720, 0), player(6, 1460, 0) }
    local state = new_state("turn", concat(cards_of(FLOP), cards_of(TURN)), players, HERO_SEAT, log)
    state.pots = { { amount = PREFLOP_POT + 3 * FLOP_BET, eligible = { 1, 5, 6 } } }
    return {
        state = state, pending = concat(flop_responses, turn_actions),
        legal = { fold = true, check = true, bet = { min = CONFIG.big_blind, max = 1140 }, all_in = 1140 },
        advice = { equity = 0.71, pot_odds = 0, explain = { key = "ui.demo.coach_check", params = {} } },
    }
end

local function frame_over()
    local pot = PREFLOP_POT + 3 * FLOP_BET
    local final = { 1140 + pot, 1240, 980, 2100, 720, 1460 }
    local log = concat(preflop_log, { flop_dealt }, flop_actions, { acted(1, "call", FLOP_BET, FLOP_BET, 1140) },
        flop_responses, { turn_dealt }, turn_actions, finish_actions,
        { { type = "uncalled_returned", seat = 1, amount = TURN_BET },
            { type = "pot_awarded", pot_index = 1, amount = pot, winners = { 1 } },
            { type = "hand_ended", stacks = final } })
    local players = {}
    for seat = 1, #final do
        players[seat] = player(seat, final[seat], 0, seat == HERO_SEAT and "active" or "folded")
    end
    local state = new_state("turn", concat(cards_of(FLOP), cards_of(TURN)), players, nil, log)
    return { state = state, pending = finish_actions }
end

local TOURNAMENT_FIELDS = {
    { entrants = 2000, remaining = 412, paid = 300, in_the_money = false, final_table = false },
    { entrants = 2000, remaining = 118, paid = 300, in_the_money = true, final_table = false },
    { entrants = 2000, remaining = 6, paid = 300, in_the_money = true, final_table = true },
}
local TOURNAMENT_LEVEL = 9

local function framed(frame, session)
    return { session = session, state = frame.state,
        turn = { legal = frame.legal, advice = frame.advice, pending_events = frame.pending } }
end

function demo.frames()
    local builders = { frame_facing_bet, frame_waiting, frame_turn, frame_over }
    local out = {}
    for index, build in ipairs(builders) do
        out[index] = framed(build(), { roster = ROSTER })
    end
    return out
end

-- The same hand at a tournament table, with the field as the players left see it.
function demo.tournament_frames()
    local out = {}
    for index, field in ipairs(TOURNAMENT_FIELDS) do
        out[index] = framed(frame_facing_bet(), { roster = ROSTER, level = TOURNAMENT_LEVEL, field = field })
    end
    return out
end

return demo
