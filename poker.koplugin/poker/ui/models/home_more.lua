local common = require("poker/ui/models/common")

local more = {}

local TABS = {
    { key = "career", icon = "house", go = { reset = "home" } },
    { key = "players", icon = "person", go = common.go("library") },
    { key = "train", icon = "book", go = common.go("training") },
    { key = "more", icon = "dots", go = common.go("home", { view = "more" }) },
}

local ENTRIES = {
    { key = "stats", to = "stats" },
    { key = "history", to = "history" },
    { key = "hall", to = "hall" },
    { key = "settings", to = "settings" },
}

function more.tabs(t, selected)
    local items = {}
    for index, tab in ipairs(TABS) do
        items[index] = { label = t("ui.home.tab." .. tab.key), icon = tab.icon, go = tab.go,
            selected = tab.key == selected }
    end
    return { kind = "tab_bar", items = items }
end

function more.page(t)
    local blocks = { { kind = "heading", text = t("ui.home.more_title") } }
    for _, entry in ipairs(ENTRIES) do
        blocks[#blocks + 1] = { kind = "chevron_row", title = t("ui.home.menu." .. entry.key),
            go = common.go(entry.to) }
    end
    return { id = "more", back = true, blocks = blocks, dock = more.tabs(t, "more") }
end

return more
