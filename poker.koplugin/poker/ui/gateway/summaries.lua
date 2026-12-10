local util = require("poker/core/util")

local summaries = {}

local SESSION_LIMIT = 300

function summaries.of_rows(rows, game)
    local out = {}
    for index, row in ipairs(rows) do
        out[index] = util.merge(row.summary, { bookmarked = game:is_bookmarked(row.summary.id) })
    end
    return out
end

function summaries.nets_oldest_first(rows)
    local out = {}
    for index = #rows, 1, -1 do out[#out + 1] = rows[index].summary.net end
    return out
end

-- Rows come newest first. A session saved without its run id falls back to the newest hand's run, and hands
-- saved without any run to the count the session reports.
function summaries.of_session(game, last)
    local rows, out = game:session_rows(last.run_id), {}
    for index = 1, math.min(#rows, last.hands, SESSION_LIMIT) do
        table.insert(out, 1, rows[index].summary)
    end
    return out
end

return summaries
