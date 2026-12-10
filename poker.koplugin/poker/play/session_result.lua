local kinds = require("poker/core/engine/kinds")
local venues = require("poker/career/venues")

local session_result = {}

-- What the player sees when a table ends. A tournament pays a prize and a cash table gives its chips back.
function session_result.of_run(run, result, left)
    local tournament = kinds.is_tournament(run.venue)
    return {
        venue_id = run.venue.id, run_id = run.run_id, bought_in = run.bought_in,
        hands = result.hands, placement = result.placement, players = result.players,
        backer_share = result.backer_share, backer = result.backer,
        chips = tournament and result.prize or result.chips,
        forfeited = tournament and result.placement == nil,
        reputation_gain = left.reputation - (run.reputation_at_sit or left.reputation),
    }
end

-- A table that was paid but never closed has no run, only the entry that was saved. Returns nil when its
-- last hand did not end the session.
function session_result.of_entry(entry, left)
    local finished = entry.result
    if not finished then
        return nil
    end
    local ran = {
        venue = venues.get(entry.venue_id), run_id = entry.run_id, bought_in = entry.bought_in,
        reputation_at_sit = entry.reputation_at_sit,
    }
    return session_result.of_run(ran, {
        hands = entry.hands, placement = finished.placement, players = entry.field and entry.field.entrants,
        prize = finished.prize, backer_share = finished.backer_share, backer = finished.backer,
    }, left)
end

return session_result
