local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local career_over = {}

local GAP = build.GAP

function career_over.initial()
    return {}
end

function career_over.top_buster(busted_by)
    local best_id, best_count
    for id, count in pairs(busted_by or {}) do
        if not best_count or count > best_count or (count == best_count and id < best_id) then
            best_id, best_count = id, count
        end
    end
    return best_id, best_count
end

local function buster_value(t, data)
    local id, count = career_over.top_buster(data.summary.busted_by)
    local character = id and data.characters[id]
    if not character then return t("ui.over.nobody") end
    return t("ui.over.buster_value", { name = character.name, times = common.count(t, "ui.count.times", count) })
end

local function days_text(t, summary)
    if not summary.days then return format.MISSING end
    return common.count(t, "ui.count.days", summary.days)
end

function career_over.page(_, data, t)
    local summary = data.summary
    return {
        id = "career_over",
        blocks = {
            { kind = "heading", text = t("ui.over.title") },
            { kind = "text", text = t("ui.over.body", { bankroll = format.money(summary.bankroll or 0),
                minimum = format.money(data.minimum_buy_in) }), before = GAP.TIGHT },
            build.fact(t("ui.over.peak"), format.money(summary.peak_bankroll), GAP.GROUP),
            build.fact(t("ui.over.hands"), common.count(t, "ui.count.hands", summary.hands)),
            build.fact(t("ui.over.biggest_pot"), format.money(summary.biggest_pot)),
            build.fact(t("ui.over.days"), days_text(t, summary)),
            build.fact(t("ui.over.buster"), buster_value(t, data)),
        },
        footer = {
            { label = t("ui.over.hall"), style = "outline", weight = 1.2, go = common.go("hall") },
            { label = t("ui.over.restart"), style = "filled", weight = 1.4, go = { effect = "new_career" } },
        },
    }
end

return career_over
