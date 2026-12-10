local actions = require("poker/core/engine/actions")
local event_types = require("poker/core/engine/event_types")
local seating = require("poker/core/engine/seats")
local state = require("poker/core/engine/state")
local util = require("poker/core/util")

local view = {}

local HEADS_UP = state.HEADS_UP
local BUTTON_AND_BLINDS = 3

view.POSITION_LABELS = { btn = "BTN", sb = "SB", bb = "BB", utg = "UTG", mp = "HJ", co = "CO" }
view.POSITION_ORDER = { "btn", "sb", "bb", "utg", "mp", "co" }

local function early_position(index, count)
    if index == 1 then
        return "utg"
    end
    return index == count and "co" or "mp"
end

local function seated_from_button(st)
    local order, seat = {}, st.button
    for _ = 1, #st.players do
        if seating.is_seated(st.players[seat]) then
            order[#order + 1] = seat
        end
        seat = seat % #st.players + 1
    end
    return order
end

function view.positions(st)
    local order = seated_from_button(st)
    local result = { [order[1]] = "btn" }
    if #order == HEADS_UP then
        result[order[2]] = "bb"
        return result
    end
    result[order[2]], result[order[3]] = "sb", "bb"
    local early = #order - BUTTON_AND_BLINDS
    for i = 1, early do
        result[order[BUTTON_AND_BLINDS + i]] = early_position(i, early)
    end
    return result
end

local function pot_total(st)
    local sum = 0
    for _, p in ipairs(st.players) do
        sum = sum + p.total_committed
    end
    return sum
end

local function profile_ids(roster)
    local ids = {}
    for _, info in ipairs(roster or {}) do
        ids[info.seat] = info.profile_id
    end
    return ids
end

local function seat_views(st, roster)
    local positions, ids, out = view.positions(st), profile_ids(roster), {}
    for i, p in ipairs(st.players) do
        out[i] = {
            seat = p.seat,
            stack = p.stack,
            committed = p.committed,
            status = p.status,
            position = positions[p.seat],
            profile_id = ids[p.seat],
        }
    end
    return out
end

-- A bot's reason for an action is for the engine log only, so this is the event anyone else may see.
function view.public_event(event)
    return util.update(event, { reason = util.CLEAR })
end

local function visible_history(log, seat)
    local history = {}
    for _, event in ipairs(log) do
        if event.type == event_types.ACTED and event.seat ~= seat and event.reason then
            history[#history + 1] = view.public_event(event)
        elseif event.type ~= event_types.HOLE_DEALT or event.seat == seat then
            history[#history + 1] = event
        end
    end
    return history
end

local function to_call(st, p)
    return math.max(0, math.min(p.stack, st.current_bet - p.committed))
end

-- The other seats still in the hand, whether the list holds engine players or the seat views of a view.
function view.opponents(seats, seat)
    local out = {}
    for _, entry in ipairs(seats) do
        if entry.seat ~= seat and seating.in_hand(entry) then
            out[#out + 1] = entry
        end
    end
    return out
end

function view.for_seat(st, seat, roster)
    local me, config = st.players[seat], st.config
    return {
        seat = seat,
        hole = me.hole,
        board = st.board,
        street = st.street,
        button = st.button,
        blinds = { small = config.small_blind, big = config.big_blind, ante = config.ante },
        pot = pot_total(st),
        to_call = to_call(st, me),
        legal = seat == st.to_act and actions.legal(st) or actions.none(),
        seats = seat_views(st, roster),
        active_opponents = #view.opponents(st.players, seat),
        history = visible_history(st.log, seat),
    }
end

return view
