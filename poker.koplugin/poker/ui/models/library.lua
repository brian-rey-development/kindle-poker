local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local library = {}

local MAX_VENUE_NAMES = 2
local UNKNOWN = "???"

local function places_text(t, places)
    local shown = { unpack(places, 1, MAX_VENUE_NAMES) }
    return t("ui.library.appears", { places = table.concat(shown, t("ui.library.and")) })
end

local function met_row(t, character, record)
    return {
        kind = "row", title = character.name, portrait = character.id, trail = format.signed_money(record.net),
        detail = common.count(t, "ui.count.hands", record.hands),
        go = common.go("character", { character_id = character.id }),
    }
end

local function locked_row(t, places)
    return { kind = "row", title = UNKNOWN, dim = true, detail = places_text(t, places) }
end

function library.initial()
    return {}
end

local function known_count(entries)
    local known = 0
    for _, entry in ipairs(entries) do
        if entry.record then known = known + 1 end
    end
    return known
end

function library.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.library.title"),
            sub = t("ui.library.progress", { known = known_count(data.entries), total = #data.entries }) },
    }
    for _, entry in ipairs(data.entries) do
        blocks[#blocks + 1] = entry.record and met_row(t, entry.character, entry.record)
            or locked_row(t, entry.places)
    end
    return { id = "library", back = true, blocks = blocks }
end

return library
