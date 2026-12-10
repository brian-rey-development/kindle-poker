local common = require("poker/ui/models/common")

local welcome = {}

local PARAGRAPH_GAP = 4
local SECTION_GAP = 22

function welcome.initial()
    return {}
end

local function section(t, key, params)
    return {
        { kind = "text", size = "s", bold = true, ink = "dark", text = t("ui.welcome." .. key .. "_title"),
            before = SECTION_GAP },
        { kind = "text", size = "m", text = t("ui.welcome." .. key, params), before = PARAGRAPH_GAP },
    }
end

local function append_all(blocks, extra)
    for _, block in ipairs(extra) do blocks[#blocks + 1] = block end
end

function welcome.page(_, data, t)
    local blocks = {
        { kind = "text", size = "m", bold = true, align = "center", text = t("ui.welcome.title") },
        { kind = "hero", label = t("ui.welcome.bankroll"), value = common.money(data.career.bankroll),
            sub = t("ui.welcome.bankroll_sub"), before = 12 },
    }
    append_all(blocks, section(t, "rule", { minimum = common.money(data.minimum_buy_in) }))
    append_all(blocks, section(t, "table", { venue = data.first_venue.name }))
    append_all(blocks, section(t, "training"))
    return {
        id = "welcome", blocks = blocks,
        footer = { { label = t("ui.welcome.begin"), style = "filled", go = { effect = "welcome_done" } } },
    }
end

return welcome
