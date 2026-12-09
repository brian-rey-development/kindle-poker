local common = require("poker/ui/models/common")

local session_end = {}

function session_end.initial()
    return {}
end

function session_end.net(data)
    return data.chips - data.bought_in
end

local function result_sub(t, data)
    return t("ui.session.carried", { bought = common.money(data.bought_in), chips = common.money(data.chips) })
end

function session_end.page(_, data, t)
    local net = session_end.net(data)
    return {
        id = "session_end",
        blocks = {
            { kind = "text", bold = true, text = t("ui.session.title", { venue = data.venue.name }) },
            { kind = "hero", label = t("ui.session.result"), value = common.signed_money(net),
                sub = result_sub(t, data), before = 24 },
            { kind = "fact", label = t("ui.session.hands"), value = common.count(t, "ui.count.hands", data.hands),
                before = 16 },
            { kind = "fact", label = t("ui.session.bankroll"), value = common.money(data.bankroll) },
        },
        footer = { { label = t("ui.session.continue"), style = "filled",
            go = { reset = "home" } } },
    }
end

return session_end
