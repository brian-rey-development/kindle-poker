local event_types = require("poker/core/engine/event_types")
local facts = require("poker/stats/facts")
local kinds = require("poker/core/engine/kinds")
local payouts = require("poker/career/payouts")
local progress = require("poker/career/progress")
local reputation = require("poker/career/reputation")
local session = require("poker/core/engine/session")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local util = require("poker/core/util")
local venues = require("poker/career/venues")

local record = {}

local function characters_dealt_in(hand_record)
    local dealt, out = facts.dealt_seats(hand_record.events), {}
    for _, info in ipairs(hand_record.roster or {}) do
        if info.character_id and dealt[info.seat] then
            out[#out + 1] = info
        end
    end
    return out
end

local function meet_characters(current, hand_record, hero)
    local met, events = util.copy(current.met), {}
    for _, info in ipairs(characters_dealt_in(hand_record)) do
        local before = met[info.character_id] or { hands = 0, net = 0 }
        met[info.character_id] = { hands = before.hands + 1, net = before.net + hero.net }
        if not current.met[info.character_id] then
            events[#events + 1] = { type = "character_met", character_id = info.character_id }
        end
    end
    return util.merge(current, { met = met }), events
end

local function was_busted(hero)
    return hero.start_stack ~= nil and hero.start_stack > 0 and hero.end_stack == 0
end

local function record_busted_by(current, hand_record, hero)
    if not was_busted(hero) then
        return current
    end
    local busted_by = util.copy(current.busted_by)
    for _, info in ipairs(characters_dealt_in(hand_record)) do
        if hero.winners[info.seat] then
            busted_by[info.character_id] = (busted_by[info.character_id] or 0) + 1
        end
    end
    return util.merge(current, { busted_by = busted_by })
end

function record.find_event(lists, kind)
    for _, events in ipairs(lists) do
        for _, event in ipairs(events or {}) do
            if event.type == kind then
                return event
            end
        end
    end
end

local RESULTS_KEPT = 10

local function paid_shares(current, venue, prize)
    if staking.covers(current, venue) then
        return staking.split(prize)
    end
    return prize, 0
end

local function result_entry(current, venue, placement, prize)
    return { venue_id = venue.id, placement = placement, field = venue.field, prize = prize, day = current.day }
end

local function pay_out(current, venue, placement, hand_number)
    local mine, backer_share = paid_shares(current, venue, payouts.prize(venue, placement))
    local backer = staking.covers(current, venue) and current.stake.backer or nil
    local events = { { type = "tournament_result", venue_id = venue.id, placement = placement, field = venue.field,
        prize = mine, backer_share = backer_share, backer = backer } }
    local changes = {
        bankroll = current.bankroll + mine,
        reputation = current.reputation + reputation.for_tournament(venue, placement),
        results = util.append_capped(current.results, result_entry(current, venue, placement, mine), RESULTS_KEPT),
    }
    if placement == payouts.FIRST_PLACE then
        changes.trophies = util.append_capped(current.trophies, { venue_id = venue.id, hand_number = hand_number })
        events[#events + 1] = { type = "trophy_won", venue_id = venue.id }
    end
    local paid = state.without(util.merge(current, changes), "seated")
    return staking.covers(current, venue) and staking.clear(paid) or paid, events
end

local function settle_tournament(current, hand_record, session_events)
    local seated = current.seated
    local venue = seated and venues.get(seated.venue_id)
    local game_over = record.find_event({ hand_record.events, session_events }, event_types.GAME_OVER)
    if not (venue and kinds.is_tournament(venue) and game_over) then
        return current, {}
    end
    return pay_out(current, venue, game_over.placement, hand_record.hand_number)
end

local function advance_table(current, hero)
    local seated = current.seated
    if seated and hero.end_stack then
        seated = util.merge(seated, { chips = hero.end_stack })
    end
    local biggest = hero.folded and current.biggest_pot or math.max(current.biggest_pot, hero.pot)
    return util.merge(current, {
        hands = current.hands + 1, biggest_pot = biggest, seated = seated,
        reputation = current.reputation + reputation.for_pot(hero),
    })
end

local function join(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, event in ipairs(list) do
            out[#out + 1] = event
        end
    end
    return out
end

-- session_events carries what the session reported when the hand finished, such as game_over, because
-- those events are not part of the hand log.
function record.apply(current, hand_record, session_events)
    local hero = facts.summarize(hand_record.events, session.HUMAN_SEAT)
    if not hero.dealt then
        return current, {}
    end
    local met, met_events = meet_characters(advance_table(current, hero), hand_record, hero)
    local busted = record_busted_by(met, hand_record, hero)
    local settled, trophy_events = settle_tournament(busted, hand_record, session_events)
    local refreshed, progress_events = progress.refresh(settled)
    return refreshed, join(met_events, trophy_events, progress_events)
end

return record
