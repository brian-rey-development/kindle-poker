local common = require("poker/ui/models/common")

local history = {}

function history.initial()
    return {}
end

local function row_of(t, summary)
    local net = summary.net
    return {
        kind = "hand_row", hero = summary.hero, board = summary.board or {},
        net_text = net == 0 and t("ui.history.even") or common.signed_money(net),
        detail = t("ui.history.hand", { n = summary.hand_number }),
        go = common.go("hand", { hand_number = summary.hand_number }),
    }
end

function history.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.history.title"), sub = t("ui.history.sub") },
    }
    if #data.summaries == 0 then
        blocks[#blocks + 1] = { kind = "text", ink = "dark", before = 12, text = t("ui.history.empty") }
    end
    for _, summary in ipairs(data.summaries) do blocks[#blocks + 1] = row_of(t, summary) end
    return { id = "history", back = true, blocks = blocks }
end

return history
