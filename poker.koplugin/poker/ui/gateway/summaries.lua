local replay = require("poker/stats/replay")
local session = require("poker/core/engine/session")
local util = require("poker/core/util")

local summaries = {}

local SESSION_LIMIT = 300
local RECORD_SUMMARIES = util.memo(nil, true)

local function build_summary(record)
    local run = replay.build(record, session.HUMAN_SEAT)
    local last = run.streets[#run.streets]
    return { id = record.id, hand_number = record.hand_number, net = run.net, hero = run.hero_cards or {},
        board = last.board, venue_id = record.venue_id, day = record.day, run_id = record.run_id,
        position = record.position, hero_hand = record.hero_hand, pot = record.pot or run.pot,
        hero_all_in = record.hero_all_in == true, big_blind = run.big_blind, flagged = replay.flagged(record) }
end

local function summary_of(record)
    return RECORD_SUMMARIES.fetch(record, build_summary, record)
end

function summaries.of_records(records, game)
    local out = {}
    for index, record in ipairs(records) do
        local summary = summary_of(record)
        out[index] = util.merge(summary, { bookmarked = game:is_bookmarked(summary.id) })
    end
    return out
end

function summaries.nets_oldest_first(records)
    local out = {}
    for index = #records, 1, -1 do out[#out + 1] = summary_of(records[index]).net end
    return out
end

-- Records come newest first. A session saved without its run id falls back to the newest record's run, and
-- hands saved without any run to the count the session reports.
function summaries.of_session(game, last)
    local records, out = game:session_records(last.run_id), {}
    for index = 1, math.min(#records, last.hands, SESSION_LIMIT) do
        table.insert(out, 1, summary_of(records[index]))
    end
    return out
end

return summaries
