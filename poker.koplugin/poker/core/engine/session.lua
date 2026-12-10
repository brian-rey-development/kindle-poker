local cards = require("poker/core/cards")
local event_types = require("poker/core/engine/event_types")
local mood = require("poker/core/engine/mood")
local rng = require("poker/core/rng")
local seating = require("poker/core/engine/seats")
local session_finish = require("poker/core/engine/session_finish")
local session_rngs = require("poker/core/engine/session_rngs")
local session_seats = require("poker/core/engine/session_seats")
local session_snapshot = require("poker/core/engine/session_snapshot")
local state = require("poker/core/engine/state")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local session = {}

session.HUMAN_SEAT = session_seats.HUMAN_SEAT
session.finish_hand = session_finish.finish_hand
session.restore = session_snapshot.restore

local update = util.update

function session.new(mode, roster, seed)
    local err = session_seats.roster_error(mode, roster)
    if err then
        return nil, err
    end
    local rngs = session_rngs.seeded(seed)
    local deal = rng.restore(rngs.deal)
    local previous_button = deal:next_int(mode.seats)
    return session_snapshot.fresh(mode, roster, session_rngs.store(rngs, "deal", deal), previous_button)
end

function session.rng(s, label)
    return rng.restore(s.rngs[label])
end

function session.with_rng(s, label, generator)
    return update(s, { rngs = session_rngs.store(s.rngs, label, generator) })
end

-- The seat infos of everyone at the table, in seat order.
function session.roster(s)
    local roster = {}
    for _, entry in ipairs(s.seats) do
        if entry.info then
            roster[#roster + 1] = entry.info
        end
    end
    return roster
end

-- How hot a seat is from 0 to 1, which the driver hands to the profiles module.
function session.mood(s, seat)
    return mood.heat(s.moods, seat)
end

function session.current_hand(s)
    return s.hand
end

function session.with_hand(s, st)
    return update(s, { hand = st })
end

local function table_config(s)
    local level = s.mode.levels[s.level]
    return {
        seats = s.mode.seats,
        small_blind = level.small_blind,
        big_blind = level.big_blind,
        ante = level.ante,
        rake = s.mode.rake,
    }
end

local function start_error(s)
    if s.over then
        return { code = "game_over" }
    end
    if s.hand then
        return { code = "hand_in_progress" }
    end
    if s.seats[session.HUMAN_SEAT].status ~= statuses.ACTIVE then
        return { code = "human_out" }
    end
    if seating.count(s.seats, seating.can_act) < seating.MIN_PLAYERS then
        return { code = "not_enough_players" }
    end
end

function session.start_hand(s)
    local err = start_error(s)
    if err then
        return nil, err
    end
    local deal = rng.restore(s.rngs.deal)
    local button = seating.after(s.seats, s.button, seating.can_act).seat
    local deck = cards.shuffle(cards.deck(), deal)
    local number = s.hand_number + 1
    local hand, events = state.new_hand(table_config(s), session_seats.stacks(s), button, deck, number)
    local next_session = update(s, {
        hand = hand,
        button = button,
        hand_number = number,
        rngs = session_rngs.store(s.rngs, "deal", deal),
    })
    return next_session, hand, events
end

function session.seat(s, seat_info, stack)
    local entry = s.seats[seat_info.seat]
    if not entry or entry.status ~= statuses.OPEN then
        return util.fail("seat_not_open", seat_info.seat)
    end
    if type(stack) ~= "number" or stack < 1 or stack ~= math.floor(stack) then
        return util.fail("invalid_stack", stack)
    end
    local info = util.deep_copy(seat_info)
    return session_seats.update(session_seats.without_mood(s, seat_info.seat), seat_info.seat,
        { info = info, stack = stack, status = statuses.ACTIVE }),
        { { type = event_types.SEATED, seat = seat_info.seat, seat_info = info, stack = stack } }
end

function session.snapshot(s)
    return util.deep_copy(s)
end

return session
