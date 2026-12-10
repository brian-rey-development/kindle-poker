local cards = require("poker/core/cards")
local event_types = require("poker/core/engine/event_types")
local pots = require("poker/core/engine/pots")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local state = {}

local FLOP_CARDS = 3
local MIN_PLAYERS = 2
local PREFLOP, FLOP, TURN, RIVER, SHOWDOWN = "preflop", "flop", "turn", "river", "showdown"
local NEXT_STREET = { [PREFLOP] = FLOP, [FLOP] = TURN, [TURN] = RIVER }
local STREET_CARDS = { [FLOP] = FLOP_CARDS, [TURN] = 1, [RIVER] = 1 }

state.MIN_PLAYERS, state.HEADS_UP = MIN_PLAYERS, MIN_PLAYERS
state.MAX_SEATS = 6
state.MAX_OPPONENTS = state.MAX_SEATS - 1
state.STREETS = { PREFLOP, FLOP, TURN, RIVER }
state.PREFLOP, state.FLOP, state.TURN, state.RIVER, state.SHOWDOWN = PREFLOP, FLOP, TURN, RIVER, SHOWDOWN

function state.slice(list, first, last)
    local out = {}
    for i = first, last or #list do
        out[#out + 1] = list[i]
    end
    return out
end

-- The only place a state is copied. Callers mutate the draft and return it as the new state.
function state.draft(st)
    local out = util.copy(st)
    out.players = {}
    for i, p in ipairs(st.players) do
        out.players[i] = util.copy(p)
    end
    out.log = state.slice(st.log, 1)
    return out
end

function state.emit(st, event)
    st.log[#st.log + 1] = event
end

function state.is_seated(p)
    return p.status ~= statuses.OUT
end

function state.in_hand(p)
    return p.status == statuses.ACTIVE or p.status == statuses.ALL_IN
end

function state.can_act(p)
    return p.status == statuses.ACTIVE
end

function state.count(players, predicate)
    local n = 0
    for _, p in ipairs(players) do
        if predicate(p) then
            n = n + 1
        end
    end
    return n
end

-- Walks the table clockwise starting after seat and may come back to seat itself last.
local function seat_after(players, seat, predicate)
    local n = #players
    for step = 1, n do
        local p = players[(seat - 1 + step) % n + 1]
        if predicate(p) then
            return p
        end
    end
end

local function needs_action(st, p, active_count)
    if p.status ~= statuses.ACTIVE then
        return false
    end
    if p.committed < st.current_bet then
        return true
    end
    return p.last_seen_bet == nil and active_count >= MIN_PLAYERS
end

local function next_actor(st, after_seat)
    local active = state.count(st.players, state.can_act)
    return seat_after(st.players, after_seat, function(p)
        return needs_action(st, p, active)
    end)
end

function state.stacks(st)
    local out = {}
    for i, p in ipairs(st.players) do
        out[i] = p.stack
    end
    return out
end

local function clockwise_seats(st)
    local order, seat = {}, st.button
    for _ = 1, #st.players do
        seat = seat % #st.players + 1
        order[#order + 1] = seat
    end
    return order
end

local function deal_cards(st, count)
    local dealt = state.slice(st.deck, 1, count)
    st.deck = state.slice(st.deck, count + 1)
    return dealt
end

local function post(st, p, amount, kind)
    local paid = math.min(p.stack, amount)
    if paid == 0 then
        return
    end
    p.stack = p.stack - paid
    p.total_committed = p.total_committed + paid
    if kind ~= event_types.BLIND.ANTE then
        p.committed = p.committed + paid
    end
    if p.stack == 0 then
        p.status = statuses.ALL_IN
    end
    state.emit(st, { type = event_types.BLIND_POSTED, seat = p.seat, amount = paid, kind = kind })
end

local function post_antes(st)
    local ante = st.config.ante
    if ante <= 0 then
        return
    end
    for _, p in ipairs(st.players) do
        if state.is_seated(p) then
            post(st, p, ante, event_types.BLIND.ANTE)
        end
    end
    st.pots = pots.build(st.players)
end

local function blind_seats(st)
    local function next_seated(seat)
        return seat_after(st.players, seat, state.is_seated).seat
    end
    local first = next_seated(st.button)
    if state.count(st.players, state.is_seated) == MIN_PLAYERS then
        return st.button, first
    end
    return first, next_seated(first)
end

local function post_blinds(st)
    local small, big = blind_seats(st)
    post(st, st.players[small], st.config.small_blind, event_types.BLIND.SMALL)
    post(st, st.players[big], st.config.big_blind, event_types.BLIND.BIG)
    return big
end

local function deal_holes(st)
    for _, p in ipairs(st.players) do
        if state.is_seated(p) then
            p.hole = deal_cards(st, cards.HAND_SIZE)
            state.emit(st, { type = event_types.HOLE_DEALT, seat = p.seat, cards = p.hole })
        end
    end
end

local function open_next_street(st)
    local street = NEXT_STREET[st.street]
    local dealt = deal_cards(st, STREET_CARDS[street])
    local board = state.slice(st.board, 1)
    for _, card in ipairs(dealt) do
        board[#board + 1] = card
    end
    st.board, st.street = board, street
    st.current_bet, st.min_raise = 0, st.config.big_blind
    for _, p in ipairs(st.players) do
        p.last_seen_bet = nil
    end
    state.emit(st, { type = event_types.STREET_DEALT, street = street, cards = dealt })
end

local function top_contributor(players)
    local top, top_total, second_total = nil, 0, 0
    for _, p in ipairs(players) do
        local total = p.total_committed
        if total > top_total then
            top, second_total, top_total = p, top_total, total
        elseif total > second_total then
            second_total = total
        end
    end
    return top, top_total - second_total
end

local function return_uncalled(st)
    local top, excess = top_contributor(st.players)
    if excess == 0 then
        return
    end
    top.stack = top.stack + excess
    top.committed = top.committed - excess
    top.total_committed = top.total_committed - excess
    state.emit(st, { type = event_types.UNCALLED_RETURNED, seat = top.seat, amount = excess })
end

local function take_rake(st)
    local rake = st.config.rake
    if not rake or #st.board < FLOP_CARDS then
        return
    end
    local net, taken = pots.take_rake(st.pots, rake)
    st.pots = net
    if taken > 0 then
        state.emit(st, { type = event_types.RAKE_TAKEN, amount = taken })
    end
end

local function pay_award(st, award)
    for i, seat in ipairs(award.winners) do
        local p = st.players[seat]
        p.stack = p.stack + award.shares[i]
    end
    state.emit(st, {
        type = event_types.POT_AWARDED,
        pot_index = award.pot_index,
        amount = award.amount,
        winners = award.winners,
        shares = award.shares,
    })
end

local function settle(st, values)
    st.pots = pots.build(st.players)
    take_rake(st)
    for _, award in ipairs(pots.award(st.pots, values, clockwise_seats(st))) do
        pay_award(st, award)
    end
    for _, p in ipairs(st.players) do
        p.committed = 0
    end
    st.current_bet, st.to_act = 0, nil
    state.emit(st, { type = event_types.HAND_ENDED, stacks = state.stacks(st) })
end

local function hand_value(p, board)
    local hole = p.hole
    local evaluator = require("poker/core/evaluator")
    return evaluator.evaluate7(hole[1], hole[2], board[1], board[2], board[3], board[4], board[5])
end

local function showdown(st)
    while st.street ~= RIVER do
        open_next_street(st)
    end
    st.street = SHOWDOWN
    local values = {}
    for _, seat in ipairs(clockwise_seats(st)) do
        local p = st.players[seat]
        if state.in_hand(p) then
            values[seat] = hand_value(p, st.board)
            state.emit(st, { type = event_types.SHOWN, seat = seat, cards = p.hole, hand_value = values[seat] })
        end
    end
    settle(st, values)
end

local function finish_uncontested(st)
    return_uncalled(st)
    local winner = seat_after(st.players, st.button, state.in_hand)
    settle(st, { [winner.seat] = 0 })
end

local function collect_street(st)
    for _, p in ipairs(st.players) do
        p.committed = 0
    end
    st.current_bet = 0
    st.pots = pots.build(st.players)
end

-- Closes the betting round and returns true when the hand must go to showdown.
local function close_round(st)
    if state.count(st.players, state.can_act) <= 1 then
        return_uncalled(st)
    end
    collect_street(st)
    if st.street == RIVER or state.count(st.players, state.can_act) <= 1 then
        return true
    end
    open_next_street(st)
    return false
end

function state.advance(st, last_seat)
    while state.count(st.players, state.in_hand) > 1 do
        local actor = next_actor(st, last_seat)
        if actor then
            st.to_act = actor.seat
            return
        end
        if close_round(st) then
            return showdown(st)
        end
        last_seat = st.button
    end
    finish_uncontested(st)
end

local function initial_players(config, seat_stacks)
    local players = {}
    for seat = 1, config.seats do
        players[seat] = { seat = seat, stack = 0, status = statuses.OUT, committed = 0, total_committed = 0 }
    end
    for _, entry in ipairs(seat_stacks) do
        local p = players[entry.seat]
        assert(p and p.status == statuses.OUT and entry.stack > 0, "invalid seat stack")
        p.stack, p.status = entry.stack, statuses.ACTIVE
    end
    return players
end

local function blank_hand(config, seat_stacks, button, deck, hand_number)
    return {
        config = config,
        hand_number = hand_number,
        button = button,
        street = PREFLOP,
        board = {},
        deck = deck,
        players = initial_players(config, seat_stacks),
        current_bet = 0,
        min_raise = config.big_blind,
        pots = {},
        log = {},
    }
end

local function announce(st)
    state.emit(st, {
        type = event_types.HAND_STARTED,
        hand_number = st.hand_number,
        button = st.button,
        stacks = state.stacks(st),
        config = st.config,
    })
end

function state.new_hand(config, seat_stacks, button, deck, hand_number)
    assert(#seat_stacks >= MIN_PLAYERS, "a hand needs at least two players")
    local st = blank_hand(config, seat_stacks, button, deck, hand_number)
    assert(state.is_seated(st.players[button]), "the button must be a seated player")
    announce(st)
    post_antes(st)
    local big_blind_seat = post_blinds(st)
    deal_holes(st)
    st.current_bet = config.big_blind
    state.advance(st, big_blind_seat)
    return st, state.slice(st.log, 1)
end

return state
