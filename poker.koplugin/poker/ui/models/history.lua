local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local history = {}

local ALL = "all"
local BIG_LOSS_BLINDS = 20
local ROW_LIMIT = 60
local FILTER_PREFIX = "filter_"
local PART_SEPARATOR = " · "
local FILTER_ORDER = { ALL, "won", "big_loss", "doubtful", "saved" }

local MATCHES = {
    [ALL] = function() return true end,
    won = function(summary) return summary.net > 0 end,
    big_loss = function(summary)
        return summary.big_blind ~= nil and summary.net < 0 and -summary.net >= BIG_LOSS_BLINDS * summary.big_blind
    end,
    doubtful = function(summary) return summary.flagged == true end,
    saved = function(summary) return summary.bookmarked == true end,
}

function history.initial()
    return { filter = ALL }
end

function history.press(state, _, id)
    local name = type(id) == "string" and id:match("^" .. FILTER_PREFIX .. "(.+)$")
    if name and MATCHES[name] then return { filter = name } end
    return state
end

local function has_review_data(summaries)
    for _, summary in ipairs(summaries) do
        if summary.flagged ~= nil then return true end
    end
    return false
end

local function visible_filters(data)
    local out = {}
    for _, name in ipairs(FILTER_ORDER) do
        if name ~= "doubtful" or has_review_data(data.summaries) then out[#out + 1] = name end
    end
    return out
end

local function current_filter(state, filters)
    for _, name in ipairs(filters) do
        if name == state.filter then return name end
    end
    return ALL
end

local function tab_items(t, filters, selected)
    local items = {}
    for index, name in ipairs(filters) do
        items[index] = { id = FILTER_PREFIX .. name, label = t("ui.history.tab." .. name), selected = name == selected }
    end
    return items
end

local function venue_names(data)
    local out = {}
    for _, venue in ipairs(data.venues or {}) do out[venue.id] = venue.name end
    return out
end

local function hero_text(summary)
    local labels = {}
    for index, card in ipairs(summary.hero or {}) do labels[index] = format.card_text(card) end
    return table.concat(labels, " ")
end

local function subtitle_of(t, summary, names)
    local parts = {}
    local function add(part)
        if part then parts[#parts + 1] = part end
    end
    add(names[summary.venue_id])
    add(summary.day and t("ui.history.day", { n = summary.day }))
    add(summary.position)
    add(common.optional_text(t, summary.hero_hand and "ui.hand_name." .. summary.hero_hand))
    if #parts == 0 then return t("ui.history.hand", { n = summary.hand_number }) end
    return table.concat(parts, PART_SEPARATOR)
end

local function row_of(t, summary, names)
    local net = summary.net
    local title = hero_text(summary)
    return {
        kind = "chevron_row", title = title ~= "" and title or t("ui.history.hand", { n = summary.hand_number }),
        value = net == 0 and t("ui.history.even") or common.signed_money(net),
        subtitle = subtitle_of(t, summary, names),
        badge = summary.bookmarked and t("ui.history.saved") or nil,
        go = common.go("hand", { id = summary.id }),
    }
end

local function matching(summaries, name)
    local out, test = {}, MATCHES[name]
    for _, summary in ipairs(summaries) do
        if test(summary) then out[#out + 1] = summary end
        if #out == ROW_LIMIT then break end
    end
    return out
end

local function about_text(t, name)
    return t("ui.history.about." .. name, { n = BIG_LOSS_BLINDS })
end

local function empty_text(t, name)
    return t(name == ALL and "ui.history.empty" or "ui.history.empty." .. name)
end

function history.page(state, data, t)
    local filters = visible_filters(data)
    local selected = current_filter(state, filters)
    local blocks = {
        { kind = "heading", text = t("ui.history.title"), sub = about_text(t, selected) },
        { kind = "tabs", items = tab_items(t, filters, selected) },
    }
    local rows = matching(data.summaries, selected)
    if #rows == 0 then
        blocks[#blocks + 1] = { kind = "text", ink = "dark", before = 12, text = empty_text(t, selected) }
    end
    local names = venue_names(data)
    for _, summary in ipairs(rows) do blocks[#blocks + 1] = row_of(t, summary, names) end
    return { id = "history", back = true, blocks = blocks }
end

return history
