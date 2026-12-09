local common = require("poker/ui/models/common")

local library = {}

local MAX_VENUE_NAMES = 2
local UNKNOWN = "???"

local function venue_ranks(venues)
    local ordered = common.sorted_copy(venues, function(a, b) return a.unlock_bankroll < b.unlock_bankroll end)
    local ranks, names = {}, {}
    for index, venue in ipairs(ordered) do
        ranks[venue.id], names[venue.id] = index, venue.name
    end
    return ranks, names
end

local function first_rank(character, ranks)
    local best = math.huge
    for _, id in ipairs(character.venues) do best = math.min(best, ranks[id] or math.huge) end
    return best
end

local function ordering(met, ranks)
    return function(a, b)
        local a_met, b_met = met[a.id], met[b.id]
        if (a_met ~= nil) ~= (b_met ~= nil) then return a_met ~= nil end
        if a_met and a_met.hands ~= b_met.hands then return a_met.hands > b_met.hands end
        local a_rank, b_rank = first_rank(a, ranks), first_rank(b, ranks)
        if a_rank ~= b_rank then return a_rank < b_rank end
        return a.id < b.id
    end
end

local function places_text(t, character, ranks, names)
    local ordered = common.sorted_copy(character.venues, function(a, b)
        return (ranks[a] or math.huge) < (ranks[b] or math.huge)
    end)
    local shown = {}
    for index = 1, math.min(#ordered, MAX_VENUE_NAMES) do shown[index] = names[ordered[index]] or ordered[index] end
    return t("ui.library.appears", { places = table.concat(shown, t("ui.library.and")) })
end

local function met_row(t, character, record)
    return {
        kind = "row", title = character.nickname, trail = common.signed_money(record.net),
        detail = t("ui.library.row_detail", { name = character.name,
            hands = common.count(t, "ui.count.hands", record.hands) }),
        go = common.go("character", { character_id = character.id }),
    }
end

local function locked_row(t, character, ranks, names)
    return { kind = "row", title = UNKNOWN, dim = true, detail = places_text(t, character, ranks, names) }
end

function library.initial()
    return {}
end

function library.page(_, data, t)
    local ranks, names = venue_ranks(data.venues)
    local known = 0
    for _, character in ipairs(data.characters) do
        if data.met[character.id] then known = known + 1 end
    end
    local blocks = {
        { kind = "heading", text = t("ui.library.title"),
            sub = t("ui.library.progress", { known = known, total = #data.characters }) },
    }
    for _, character in ipairs(common.sorted_copy(data.characters, ordering(data.met, ranks))) do
        local record = data.met[character.id]
        blocks[#blocks + 1] = record and met_row(t, character, record) or locked_row(t, character, ranks, names)
    end
    return { id = "library", back = true, blocks = blocks }
end

return library
