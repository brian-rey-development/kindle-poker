local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local regulars = require("poker/career/regulars")

local library = {}

local MAX_VENUE_NAMES = 2
local UNKNOWN = "???"

local function places_text(t, book, character)
    local places = { unpack(book.places(character), 1, MAX_VENUE_NAMES) }
    return t("ui.library.appears", { places = table.concat(places, t("ui.library.and")) })
end

local function met_row(t, character, record)
    return {
        kind = "row", title = character.name, portrait = character.id, trail = format.signed_money(record.net),
        detail = common.count(t, "ui.count.hands", record.hands),
        go = common.go("character", { character_id = character.id }),
    }
end

local function locked_row(t, book, character)
    return { kind = "row", title = UNKNOWN, dim = true, detail = places_text(t, book, character) }
end

function library.initial()
    return {}
end

local function known_count(data)
    local known = 0
    for _, character in ipairs(data.characters) do
        if data.met[character.id] then known = known + 1 end
    end
    return known
end

function library.page(_, data, t)
    local book = regulars.book(data.venues)
    local blocks = {
        { kind = "heading", text = t("ui.library.title"),
            sub = t("ui.library.progress", { known = known_count(data), total = #data.characters }) },
    }
    for _, character in ipairs(book.order(data.characters, data.met)) do
        local record = data.met[character.id]
        blocks[#blocks + 1] = record and met_row(t, character, record) or locked_row(t, book, character)
    end
    return { id = "library", back = true, blocks = blocks }
end

return library
