local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local games = require("poker/ui/models/games")
local hand_filters = require("poker/stats/hand_filters")
local lines = require("poker/ui/models/lines")

local history = {}

local ALL = hand_filters.ALL
local FILTER_PREFIX = "filter_"

function history.initial()
    return { filter = ALL }
end

function history.press(state, _, id)
    local name = type(id) == "string" and id:match("^" .. FILTER_PREFIX .. "(.+)$")
    if name and hand_filters.is_known(name) then return { filter = name } end
    return state
end

local function current_filter(state, filters)
    for _, name in ipairs(filters) do
        if name == state.filter then return name end
    end
    return ALL
end

local function filter_tabs(t, filters, selected)
    local entries = {}
    for index, name in ipairs(filters) do entries[index] = { name = name, label = t("ui.history.tab." .. name) } end
    return build.tabs(FILTER_PREFIX, entries, selected)
end

local function venue_names(data)
    local out = {}
    for _, venue in ipairs(data.venues or {}) do out[venue.id] = venue.name end
    return out
end

local function subtitle_of(t, summary, names)
    return format.join(
        names[summary.venue_id],
        summary.day and lines.day(t, summary.day),
        summary.position,
        common.optional_text(t, summary.hero_hand and "ui.hand_name." .. summary.hero_hand)
    )
end

local function row_of(t, summary, names)
    local net = summary.net
    return {
        kind = "chevron_row", cards = summary.hero, title = t("ui.history.hand", { n = summary.hand_number }),
        value = common.net_value(t, net, "ui.history.even"),
        subtitle = subtitle_of(t, summary, names),
        badge = summary.bookmarked and t("ui.history.saved") or nil,
        go = common.go("hand", { id = summary.id }),
    }
end

local function about_text(t, name)
    return t("ui.history.about." .. name, { n = hand_filters.BIG_LOSS_BLINDS })
end

local function empty_text(t, name, game)
    if name ~= ALL then return t("ui.history.empty." .. name) end
    return t(game and "ui.history.game_empty" or "ui.history.empty")
end

-- The hands of one visit are headed by where it was and how it went.
local function heading_of(t, data, selected)
    local game = data.game
    if not game then
        return { kind = "heading", text = t("ui.history.title"), sub = about_text(t, selected) }
    end
    if game.hands == 0 then return { kind = "heading", text = t("ui.menu.table_hands") } end
    local venue = games.venue_of(data.venues, game.venue_id)
    return { kind = "heading", text = venue and venue.name or t("ui.history.title"),
        sub = format.join(game.day and lines.day(t, game.day), games.result(t, game, venue)) }
end

function history.page(state, data, t)
    local filters = hand_filters.available(data.summaries)
    local selected = current_filter(state, filters)
    local blocks = { heading_of(t, data, selected), filter_tabs(t, filters, selected) }
    -- One visit lists all its hands, so the list agrees with the totals above it.
    local rows = hand_filters.apply(data.summaries, selected, data.game and #data.summaries)
    if #rows == 0 then
        blocks[#blocks + 1] = build.text(empty_text(t, selected, data.game), build.GAP.PARAGRAPH, { ink = "dark" })
    end
    local names = venue_names(data)
    for _, summary in ipairs(rows) do blocks[#blocks + 1] = row_of(t, summary, names) end
    return { id = "history", back = true, blocks = blocks }
end

return history
