local cards = require("poker/core/cards")
local draft = require("poker/core/engine/draft")
local event_types = require("poker/core/engine/event_types")
local pots = require("poker/core/engine/pots")
local seats = require("poker/core/engine/seats")
local statuses = require("poker/core/engine/statuses")
local streets = require("poker/core/engine/streets")

local hand_start = {}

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
    draft.emit(st, { type = event_types.BLIND_POSTED, seat = p.seat, amount = paid, kind = kind })
end

local function post_antes(st)
    local ante = st.config.ante
    if ante <= 0 then
        return
    end
    for _, p in ipairs(st.players) do
        if seats.is_seated(p) then
            post(st, p, ante, event_types.BLIND.ANTE)
        end
    end
    st.pots = pots.build(st.players)
end

local function blind_seats(st)
    local function next_seated(seat)
        return seats.after(st.players, seat, seats.is_seated).seat
    end
    local first = next_seated(st.button)
    if seats.count(st.players, seats.is_seated) == seats.MIN_PLAYERS then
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
        if seats.is_seated(p) then
            p.hole = draft.deal_cards(st, cards.HAND_SIZE)
            draft.emit(st, { type = event_types.HOLE_DEALT, seat = p.seat, cards = p.hole })
        end
    end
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
        street = streets.PREFLOP,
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
    draft.emit(st, {
        type = event_types.HAND_STARTED,
        hand_number = st.hand_number,
        button = st.button,
        stacks = seats.stacks(st),
        config = st.config,
    })
end


-- Posts antes and blinds and deals the holes. Returns the new state and the seat of the big blind.
function hand_start.begin(config, seat_stacks, button, deck, hand_number)
    assert(#seat_stacks >= seats.MIN_PLAYERS, "a hand needs at least two players")
    local st = blank_hand(config, seat_stacks, button, deck, hand_number)
    assert(seats.is_seated(st.players[button]), "the button must be a seated player")
    announce(st)
    post_antes(st)
    local big_blind_seat = post_blinds(st)
    deal_holes(st)
    st.current_bet = config.big_blind
    return st, big_blind_seat
end

return hand_start
