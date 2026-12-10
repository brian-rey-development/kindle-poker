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

-- Old hands carry no run, so for them a new day also starts a new visit.
local function starts_game(game, summary)
    if not game or game.run_id ~= summary.run_id or game.venue_id ~= summary.venue_id then return true end
    return summary.run_id == nil and game.day ~= summary.day
end

-- One entry per visit to a table, from summaries newest first and in the same order.
function summaries.games(list)
    local out = {}
    for _, summary in ipairs(list) do
        if starts_game(out[#out], summary) then
            out[#out + 1] = { run_id = summary.run_id, venue_id = summary.venue_id, day = summary.day,
                newest_id = summary.id, hands = 0, net = 0 }
        end
        local game = out[#out]
        game.hands, game.net, game.oldest_id = game.hands + 1, game.net + summary.net, summary.id
    end
    return out
end

-- The hands of one visit, named by its run or by the ids it spans.
function summaries.within(list, scope)
    local out = {}
    for _, summary in ipairs(list) do
        local inside
        if scope.run_id then
            inside = summary.run_id == scope.run_id
        else
            inside = summary.id >= scope.oldest_id and summary.id <= scope.newest_id
        end
        if inside then out[#out + 1] = summary end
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
