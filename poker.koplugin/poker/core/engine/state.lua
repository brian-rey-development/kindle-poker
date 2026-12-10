local draft = require("poker/core/engine/draft")
local hand_start = require("poker/core/engine/hand_start")
local seats = require("poker/core/engine/seats")
local settlement = require("poker/core/engine/settlement")
local streets = require("poker/core/engine/streets")

local state = {}

state.MIN_PLAYERS, state.HEADS_UP = seats.MIN_PLAYERS, seats.MIN_PLAYERS
state.MAX_SEATS = 6
state.MAX_OPPONENTS = state.MAX_SEATS - 1
state.STREETS = streets.ORDER
state.PREFLOP, state.FLOP, state.TURN, state.RIVER, state.SHOWDOWN = streets.PREFLOP, streets.FLOP, streets.TURN,
    streets.RIVER, streets.SHOWDOWN

local function needs_action(st, p, active_count)
    if not seats.can_act(p) then
        return false
    end
    if p.committed < st.current_bet then
        return true
    end
    return p.last_seen_bet == nil and active_count >= seats.MIN_PLAYERS
end

local function next_actor(st, after_seat)
    local active = seats.count(st.players, seats.can_act)
    return seats.after(st.players, after_seat, function(p)
        return needs_action(st, p, active)
    end)
end

-- Closes the betting round and returns true when the hand must go to showdown.
local function close_round(st)
    if seats.count(st.players, seats.can_act) <= 1 then
        settlement.return_uncalled(st)
    end
    streets.collect(st)
    if st.street == streets.RIVER or seats.count(st.players, seats.can_act) <= 1 then
        return true
    end
    streets.open_next(st)
    return false
end

function state.advance(st, last_seat)
    while seats.count(st.players, seats.in_hand) > 1 do
        local actor = next_actor(st, last_seat)
        if actor then
            st.to_act = actor.seat
            return
        end
        if close_round(st) then
            return settlement.showdown(st)
        end
        last_seat = st.button
    end
    settlement.finish_uncontested(st)
end

function state.new_hand(config, seat_stacks, button, deck, hand_number)
    local st, big_blind_seat = hand_start.begin(config, seat_stacks, button, deck, hand_number)
    state.advance(st, big_blind_seat)
    return st, draft.slice(st.log, 1)
end

return state
