local facts = require("poker/stats/facts")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local record = {}

local HUMAN_SEAT = 1

local function copy_map(map)
    local out = {}
    for k, v in pairs(map) do
        out[k] = v
    end
    return out
end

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
    local met, events = copy_map(current.met), {}
    for _, info in ipairs(characters_dealt_in(hand_record)) do
        local before = met[info.character_id] or { hands = 0, net = 0 }
        met[info.character_id] = { hands = before.hands + 1, net = before.net + hero.net }
        if not current.met[info.character_id] then
            events[#events + 1] = { type = "character_met", character_id = info.character_id }
        end
    end
    return state.with(current, { met = met }), events
end

local function was_busted(hero)
    return hero.start_stack ~= nil and hero.start_stack > 0 and hero.end_stack == 0
end

local function record_busted_by(current, hand_record, hero)
    if not was_busted(hero) then
        return current
    end
    local busted_by = copy_map(current.busted_by)
    for _, info in ipairs(characters_dealt_in(hand_record)) do
        if hero.winners[info.seat] then
            busted_by[info.character_id] = (busted_by[info.character_id] or 0) + 1
        end
    end
    return state.with(current, { busted_by = busted_by })
end

local function find_event(lists, kind)
    for _, events in ipairs(lists) do
        for _, event in ipairs(events or {}) do
            if event.type == kind then
                return event
            end
        end
    end
end

local function append(list, item)
    local out = {}
    for i, value in ipairs(list) do
        out[i] = value
    end
    out[#out + 1] = item
    return out
end

local function pay_out(current, venue, placement, hand_number)
    local changes = { bankroll = current.bankroll + venues.payout(venue, placement) }
    local events = {}
    if placement == 1 then
        changes.trophies = append(current.trophies, { venue_id = venue.id, hand_number = hand_number })
        events[1] = { type = "trophy_won", venue_id = venue.id }
    end
    return state.without(state.with(current, changes), "seated"), events
end

local function settle_tournament(current, hand_record, session_events)
    local seated = current.seated
    local venue = seated and venues.get(seated.venue_id)
    local game_over = find_event({ hand_record.events, session_events }, "game_over")
    if not (venue and venue.kind == "tournament" and game_over) then
        return current, {}
    end
    return pay_out(current, venue, game_over.placement, hand_record.hand_number)
end

local function advance_table(current, hero)
    local seated = current.seated
    if seated and hero.end_stack then
        seated = state.with(seated, { chips = hero.end_stack })
    end
    local biggest = hero.folded and current.biggest_pot or math.max(current.biggest_pot, hero.pot)
    return state.with(current, { hands = current.hands + 1, biggest_pot = biggest, seated = seated })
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
    local hero = facts.summarize(hand_record.events, HUMAN_SEAT)
    if not hero.dealt then
        return current, {}
    end
    local met, met_events = meet_characters(advance_table(current, hero), hand_record, hero)
    local busted = record_busted_by(met, hand_record, hero)
    local settled, trophy_events = settle_tournament(busted, hand_record, session_events)
    local unlocked, unlock_events = state.unlock_reached(state.raise_peak(settled))
    return unlocked, join(met_events, trophy_events, unlock_events)
end

return record
