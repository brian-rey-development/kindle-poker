local career_record = require("poker/career/record")
local event_types = require("poker/core/engine/event_types")
local field_table = require("poker/play/field_table")
local hand_record = require("poker/stats/hand_record")
local refill = require("poker/play/refill")
local session = require("poker/core/engine/session")
local util = require("poker/core/util")

local settle = {}

local HERO = session.HUMAN_SEAT

local function roster_of(current)
    local roster = {}
    for _, entry in ipairs(current.seats) do
        if entry.info then
            roster[#roster + 1] = entry.info
        end
    end
    return roster
end

-- The session and the events when a hand ends, with the field that the rest of a tournament plays on in
-- the background.
local function finish_hand(args)
    if not args.field then
        return session.finish_hand(args.session, args.hand)
    end
    return field_table.finish(args)
end

local function refilled(args, finished, events, field)
    local filled = util.merge(args, { session = finished, events = events, hand_number = args.hand.hand_number })
    if not field then
        return refill.cash(filled)
    end
    return field_table.refill(util.merge(filled, { field = field }))
end

local function result_of(session_events, career_events)
    local over = career_record.find_event({ session_events }, event_types.GAME_OVER)
    if not over then
        return nil
    end
    local paid = career_record.find_event({ career_events }, "tournament_result")
    return {
        placement = over.placement, prize = paid and paid.prize or 0, backer_share = paid and paid.backer_share,
        backer = paid and paid.backer,
    }
end

-- What a finished hand does to the player and the table, without touching either: the career with the hand
-- paid in, the table seated again, the hand record, the end of the session if this hand ended it and the
-- field that is left.
function settle.hand(run, current)
    local args = {
        session = run.session, hand = run.hand, venue = run.venue, field = run.field, seed = run.seed,
        career = current,
    }
    local roster = roster_of(run.session)
    local finished, events, field = finish_hand(args)
    local record = hand_record.build(current.hands + 1, run.hand, run.venue.kind, roster, {
        venue_id = run.venue.id, day = current.day, run_id = run.run_id, hero_seat = HERO,
    })
    local updated, career_events = career_record.apply(current, record, events)
    return {
        career = updated, record = record, field = field, session = refilled(args, finished, events, field),
        result = result_of(events, career_events),
    }
end

return settle
