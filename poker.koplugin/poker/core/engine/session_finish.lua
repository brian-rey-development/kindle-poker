local draft = require("poker/core/engine/draft")
local event_types = require("poker/core/engine/event_types")
local kinds = require("poker/core/engine/kinds")
local mood = require("poker/core/engine/mood")
local reducer = require("poker/core/engine/reducer")
local session_seats = require("poker/core/engine/session_seats")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local session_finish = {}

local CLEAR, update = util.CLEAR, util.update

local function started_stack(hand, seat)
    return hand.log[1].stacks[seat]
end

-- Worst finish first: smaller starting stack, then the higher seat number.
local function played_in(hand, seat)
    return hand.players[seat].status ~= statuses.OUT
end

local function busted_seats(s, hand)
    local busted = {}
    for seat in ipairs(s.seats) do
        if played_in(hand, seat) and hand.players[seat].stack == 0 then
            busted[#busted + 1] = seat
        end
    end
    table.sort(busted, function(a, b)
        local sa, sb = started_stack(hand, a), started_stack(hand, b)
        if sa ~= sb then
            return sa < sb
        end
        return a > b
    end)
    return busted
end

local function copy_stacks(s, hand)
    local seats = draft.slice(s.seats, 1)
    for seat, entry in ipairs(seats) do
        if played_in(hand, seat) then
            seats[seat] = update(entry, { stack = hand.players[seat].stack })
        end
    end
    return update(s, { seats = seats })
end

local function eliminate(s, events, seat, placement)
    events[#events + 1] = { type = event_types.ELIMINATED, seat = seat, placement = placement }
    s = session_seats.without_mood(s, seat)
    if seat == session_seats.HUMAN_SEAT then
        return session_seats.update(s, seat, { stack = 0, status = statuses.OUT })
    end
    events[#events + 1] = { type = event_types.SEAT_OPENED, seat = seat }
    return session_seats.update(s, seat, { stack = 0, status = statuses.OPEN, info = CLEAR })
end

local function eliminate_all(s, busted, events, elsewhere)
    local alive = session_seats.count_status(s, statuses.ACTIVE) + elsewhere
    local placements = {}
    for i, seat in ipairs(busted) do
        local placement = kinds.is_tournament(s.mode) and alive - i + 1 or nil
        placements[seat] = placement
        s = eliminate(s, events, seat, placement)
    end
    return s, placements
end

local function advance_level(s, events)
    local levels = s.mode.levels
    local hands_played = s.hands_in_level + 1
    if s.level >= #levels or hands_played < levels[s.level].hands then
        return update(s, { hands_in_level = hands_played })
    end
    local level = levels[s.level + 1]
    events[#events + 1] = {
        type = event_types.LEVEL_UP,
        level = s.level + 1,
        small_blind = level.small_blind,
        big_blind = level.big_blind,
        ante = level.ante,
    }
    return update(s, { level = s.level + 1, hands_in_level = 0 })
end

local function sole_survivor(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == statuses.ACTIVE then
            return entry.seat
        end
    end
end

local function last_standing(s, alive, elsewhere)
    return alive == 1 and elsewhere == 0 and kinds.is_tournament(s.mode)
end

local function game_result(s, placements, elsewhere)
    local human, alive = s.seats[session_seats.HUMAN_SEAT], session_seats.count_status(s, statuses.ACTIVE)
    if human.status == statuses.OUT then
        local decided = alive == 1 and elsewhere == 0
        return { placement = placements[session_seats.HUMAN_SEAT], winner_seat = decided and sole_survivor(s) or nil }
    end
    if human.status == statuses.ACTIVE and last_standing(s, alive, elsewhere) then
        return { placement = kinds.is_tournament(s.mode) and 1 or nil, winner_seat = session_seats.HUMAN_SEAT }
    end
end

local function conclude(s, placements, events, elsewhere)
    local result = game_result(s, placements, elsewhere)
    if not result then
        return s
    end
    events[#events + 1] = {
        type = event_types.GAME_OVER, placement = result.placement, winner_seat = result.winner_seat,
    }
    return update(s, { over = true })
end

-- opts.elsewhere counts the players of a tournament who are not at this table, so the placements and
-- the end of the game follow the whole field.
function session_finish.finish_hand(s, hand, opts)
    if not reducer.is_over(hand) then
        return util.fail("hand_not_over")
    end
    local events, elsewhere = {}, opts and opts.elsewhere or 0
    local cooled = update(copy_stacks(s, hand), { moods = mood.after_hand(s.moods, hand) })
    local settled, placements = eliminate_all(cooled, busted_seats(s, hand), events, elsewhere)
    settled = conclude(advance_level(settled, events), placements, events, elsewhere)
    return update(settled, { hand = CLEAR }), events
end

return session_finish
