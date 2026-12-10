local build = require("poker/ui/models/blocks")
local career_over = require("poker/ui/models/career_over")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local hall = {}

local function by_peak(a, b)
    return a.peak_bankroll > b.peak_bankroll
end

local function detail_of(t, data, summary)
    local character = data.characters[career_over.top_buster(summary.busted_by) or ""]
    return format.join(
        common.count(t, "ui.count.hands", summary.hands),
        summary.days and common.count(t, "ui.count.days", summary.days),
        character and t("ui.hall.busted_by", { name = character.name })
    )
end

local function row_of(t, data, summary, rank)
    return {
        kind = "row", title = format.money(summary.peak_bankroll), detail = detail_of(t, data, summary),
        trail = rank == 1 and t("ui.hall.best") or nil,
    }
end

function hall.initial()
    return {}
end

function hall.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.hall.title"), sub = t("ui.hall.sub") },
    }
    local careers = common.sorted_copy(data.careers, by_peak)
    if #careers == 0 then
        blocks[#blocks + 1] = { kind = "text", ink = "dark", text = t("ui.hall.empty"), before = build.GAP.PARAGRAPH }
    end
    for rank, summary in ipairs(careers) do
        blocks[#blocks + 1] = row_of(t, data, summary, rank)
    end
    return { id = "hall", back = true, blocks = blocks }
end

return hall
