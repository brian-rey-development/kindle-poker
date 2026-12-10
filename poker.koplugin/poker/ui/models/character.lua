local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local character_model = {}

local BIO_LINES = 6
local SMALL_SAMPLE = 30
local GAP = build.GAP
local OBSERVED = {
    { key = "vpip", label = "ui.observed.vpip" },
    { key = "pfr", label = "ui.observed.pfr" },
    { key = "af", label = "ui.observed.af" },
    { key = "wtsd", label = "ui.observed.wtsd" },
}

function character_model.initial()
    return {}
end

local function record_blocks(t, record)
    local result = common.net_value(t, record.net, "ui.character.even")
    return {
        build.fact(t("ui.character.hands"), common.count(t, "ui.count.hands", record.hands), GAP.TIGHT),
        build.fact(t("ui.character.net"), result),
    }
end

local function observed_blocks(t, observed)
    local blocks = {
        build.section(t("ui.character.observed"), GAP.SECTION),
        build.fact(t("ui.observed.hands"), format.chips(observed.hands), GAP.TIGHT),
    }
    if observed.hands == 0 then
        blocks[#blocks + 1] = { kind = "text", text = t("ui.observed.none"), size = "s", before = GAP.TIGHT }
        return blocks
    end
    for _, field in ipairs(OBSERVED) do
        blocks[#blocks + 1] = build.fact(t(field.label), format.metric(field.key, observed[field.key]))
    end
    if observed.hands < SMALL_SAMPLE then
        blocks[#blocks + 1] = { kind = "text", text = t("ui.observed.small"), size = "s", before = GAP.TIGHT, max_lines = 2 }
    end
    return blocks
end

function character_model.page(_, data, t)
    local character = data.character
    local blocks = {
        { kind = "heading", text = character.name, portrait = character.id },
        build.fact(t("ui.character.age"), t("ui.character.years", { n = character.age }), GAP.TIGHT),
        build.fact(t("ui.character.origin"), character.origin),
        { kind = "text", text = character.bio, max_lines = BIO_LINES, before = GAP.PARAGRAPH },
        build.section(t("ui.character.record"), GAP.SECTION),
    }
    common.append(blocks, record_blocks(t, data.record or { hands = 0, net = 0 }),
        observed_blocks(t, data.observed or { hands = 0 }))
    return { id = "character", back = true, blocks = blocks }
end

return character_model
