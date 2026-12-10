local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local kinds = require("poker/core/engine/kinds")
local lines = require("poker/ui/models/lines")

-- Every visit to a table, newest first, each one tap away from its hands. data is { games = { { venue_id, day,
-- hands, net, oldest_id, newest_id } }, venues }.
local games = {}

local MAX_GAMES = 40

function games.initial()
    return {}
end

function games.venue_of(venues, id)
    for _, venue in ipairs(venues or {}) do
        if venue.id == id then return venue end
    end
    return nil
end

-- The hands of a tournament win chips, not money, so their sum says nothing about what the player took home.
function games.result(t, entry, venue)
    if venue and kinds.is_tournament(venue) then return t("ui.history.tournament") end
    return common.net_value(t, entry.net, "ui.history.even")
end

local function row_of(t, entry, venue)
    return {
        kind = "chevron_row", title = venue and venue.name or t("ui.history.title"),
        subtitle = format.join(entry.day and lines.day(t, entry.day),
            common.count(t, "ui.count.hands", entry.hands)),
        value = games.result(t, entry, venue),
        go = common.go("history", { oldest_id = entry.oldest_id, newest_id = entry.newest_id }),
    }
end

local function all_hands_row(t)
    return { kind = "chevron_row", title = t("ui.history.all_hands"), subtitle = t("ui.history.all_hands_about"),
        go = common.go("history") }
end

function games.page(_, data, t)
    local blocks = { { kind = "heading", text = t("ui.history.title"), sub = t("ui.history.games_about") } }
    if #data.games == 0 then
        blocks[#blocks + 1] = build.text(t("ui.history.empty"), build.GAP.PARAGRAPH, { ink = "dark" })
    else
        blocks[#blocks + 1] = all_hands_row(t)
    end
    for index = 1, math.min(#data.games, MAX_GAMES) do
        local entry = data.games[index]
        blocks[#blocks + 1] = row_of(t, entry, games.venue_of(data.venues, entry.venue_id))
    end
    return { id = "games", back = true, blocks = blocks }
end

return games
