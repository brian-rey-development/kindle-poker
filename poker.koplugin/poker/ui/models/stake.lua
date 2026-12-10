local common = require("poker/ui/models/common")
local lines = require("poker/ui/models/lines")

local stake = {}

local BODY_GAP = 16
local PARAGRAPH_GAP = 12

function stake.initial()
    return {}
end

function stake.page(_, data, t)
    local offer, venue = data.stake, data.venue
    local params = {
        name = lines.first_name(data.by_id, offer.backer), venue = venue.name, amount = common.money(offer.entry),
        weekday = lines.weekday(t, venue.weekday),
    }
    return {
        id = "stake",
        blocks = {
            { kind = "heading", text = t("ui.stake.title") },
            { kind = "text", before = BODY_GAP, text = t("ui.stake.body", params) },
            { kind = "text", before = PARAGRAPH_GAP, text = t("ui.stake.terms") },
            { kind = "text", before = PARAGRAPH_GAP, text = t("ui.stake.risk") },
            { kind = "text", bold = true, before = PARAGRAPH_GAP, text = t("ui.stake.when", params) },
        },
        footer = {
            { label = t("ui.stake.decline"), style = "outline", weight = 1, go = { effect = "decline_stake" } },
            { label = t("ui.stake.accept"), style = "filled", weight = 1.3, go = { effect = "accept_stake" } },
        },
    }
end

return stake
