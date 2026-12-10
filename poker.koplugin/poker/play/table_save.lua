local session = require("poker/core/engine/session")

local table_save = {}

-- What a saved table keeps of a run, besides the venue and the session snapshot.
local PERSISTED = { "run_id", "seed", "bought_in", "reputation_at_sit", "hands", "pending", "result", "field" }

local function copy_persisted(from, into)
    for _, key in ipairs(PERSISTED) do
        into[key] = from[key]
    end
    return into
end

function table_save.entry(run)
    return copy_persisted(run, { venue_id = run.venue.id, snapshot = session.snapshot(run.session) })
end

-- Gives run back what its saved entry kept.
function table_save.restore(entry, run)
    return copy_persisted(entry, run)
end

-- A run that could not be written stays marked, so the next flush tries again.
function table_save.write(run, career_state, options)
    local ok, err = run.game:commit(career_state, table_save.entry(run), options)
    run.unsaved = not ok
    return ok, err
end

function table_save.flush(run, options)
    if not run.unsaved then
        return true
    end
    return table_save.write(run, nil, options)
end

return table_save
