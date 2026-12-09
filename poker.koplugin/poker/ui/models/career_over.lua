local common = require("poker/ui/models/common")

local career_over = {}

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
    return t("ui.over.buster_value", { name = character.nickname, times = common.count(t, "ui.count.times", count) })
end

local function fact(label, value, before)
    return { kind = "fact", label = label, value = value, before = before }
end

function career_over.page(_, data, t)
    local summary = data.summary
    return {
        id = "career_over",
        blocks = {
            { kind = "heading", text = t("ui.over.title") },
            { kind = "text", text = t("ui.over.body", { bankroll = common.money(summary.bankroll or 0),
                minimum = common.money(data.minimum_buy_in) }), before = 4 },
            fact(t("ui.over.peak"), common.money(summary.peak_bankroll), 18),
            fact(t("ui.over.hands"), common.count(t, "ui.count.hands", summary.hands)),
            fact(t("ui.over.biggest_pot"), common.money(summary.biggest_pot)),
            fact(t("ui.over.days"), summary.days and common.count(t, "ui.count.days", summary.days) or "-"),
            fact(t("ui.over.buster"), buster_value(t, data)),
        },
        footer = {
            { label = t("ui.over.hall"), style = "outline", weight = 1.2, go = common.go("hall") },
            { label = t("ui.over.restart"), style = "filled", weight = 1.4, go = { effect = "new_career" } },
        },
    }
end

return career_over
