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

local function blocks_of(t, data)
    local blocks = {
        { kind = "text", bold = true, text = t("ui.session.title", { venue = data.venue.name }) },
        { kind = "hero", label = t("ui.session.result"), value = common.signed_money(session_end.net(data)),
            sub = result_sub(t, data), before = 24 },
        { kind = "fact", label = t("ui.session.hands"), value = common.count(t, "ui.count.hands", data.hands),
            before = 16 },
    }
    if data.placement then
        blocks[#blocks + 1] = { kind = "fact", label = t("ui.session.place"),
            value = t("ui.session.place_of", { place = data.placement, players = data.players }) }
    end
    blocks[#blocks + 1] = { kind = "fact", label = t("ui.session.bankroll"), value = common.money(data.bankroll) }
    return blocks
end

function session_end.page(_, data, t)
    return {
        id = "session_end",
        blocks = blocks_of(t, data),
        footer = { { label = t("ui.session.continue"), style = "filled",
            go = { reset = data.over and "career_over" or "home" } } },
    }
end

return session_end
