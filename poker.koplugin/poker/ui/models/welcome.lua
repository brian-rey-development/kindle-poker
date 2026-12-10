local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local welcome = {}

local GAP = build.GAP

function welcome.initial()
    return {}
end

local function section(t, key, params)
    return {
        build.section(t("ui.welcome." .. key .. "_title"), GAP.CHAPTER),
        { kind = "text", size = "m", text = t("ui.welcome." .. key, params), before = GAP.TIGHT },
    }
end

function welcome.page(_, data, t)
    local blocks = {
        { kind = "text", size = "m", bold = true, align = "center", text = t("ui.welcome.title") },
        { kind = "hero", label = t("ui.welcome.bankroll"), value = format.money(data.career.bankroll),
            sub = t("ui.welcome.bankroll_sub"), before = GAP.PARAGRAPH },
    }
    common.append(blocks, section(t, "rule", { minimum = format.money(data.minimum_buy_in) }),
        section(t, "table", { venue = data.first_venue.name }), section(t, "training"))
    return {
        id = "welcome", blocks = blocks,
        footer = { { label = t("ui.welcome.begin"), style = "filled", go = { effect = "welcome_done" } } },
    }
end

return welcome
