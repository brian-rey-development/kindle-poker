local metrics = require("poker/stats/metrics")
local replay = require("poker/stats/replay")
local session = require("poker/core/engine/session")

local hand_row = {}

-- Raise it when a row changes, so the saved rows are built again from the hands.
hand_row.VERSION = 1

local HERO = session.HUMAN_SEAT

local function summary_of(record)
    local run = replay.build(record, HERO)
    local last = run.streets[#run.streets]
    return { id = record.id, hand_number = record.hand_number, net = run.net, hero = run.hero_cards or {},
        board = last.board, venue_id = record.venue_id, day = record.day, run_id = record.run_id,
        position = record.position, hero_hand = record.hero_hand, pot = record.pot or run.pot,
        hero_all_in = record.hero_all_in == true, big_blind = run.big_blind, flagged = replay.flagged(record) }
end

local function rivals_of(record)
    local out = {}
    for _, info in ipairs(record.roster) do
        if info.character_id then
            out[info.character_id] = metrics.counts(record, info.seat)
        end
    end
    return out
end

-- Everything the screens read about many hands at once, as ids and numbers, so they never load the hands.
function hand_row.row_of(record)
    return {
        version = hand_row.VERSION, summary = summary_of(record), hero = metrics.counts(record, HERO),
        rivals = rivals_of(record),
    }
end

return hand_row
