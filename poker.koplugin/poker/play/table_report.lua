local analyze = require("poker/coach/analyze")
local field = require("poker/career/field")
local kinds = require("poker/core/engine/kinds")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local view = require("poker/core/engine/view")

local table_report = {}

local HERO = session.HUMAN_SEAT

-- The coach reads the table like the player does, so its view has no roster and no hidden profile.
function table_report.advice(run)
    if not run:hero_turn() then
        return nil
    end
    local label = "advice:" .. run.hand.hand_number .. ":" .. #run.hand.log
    return (analyze.advise(view.for_seat(run.hand, HERO), rng.derive(run.seed, label), run.clock,
        run.budgets.advise_ms))
end

function table_report.describe(run)
    local roster = {}
    for _, entry in ipairs(run.session.seats) do
        if entry.info then
            roster[#roster + 1] = { seat = entry.seat, name = entry.info.name }
        end
    end
    local level = kinds.is_tournament(run.venue) and run.session.level or nil
    return { roster = roster, level = level, field = run.field and field.status(run.field, run.venue) }
end

return table_report
