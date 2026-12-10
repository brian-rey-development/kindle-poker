local common = require("poker/ui/models/common")

local character_model = {}

local BIO_LINES = 6
local SMALL_SAMPLE = 30
local SECTION_BEFORE = 20
local function section(text)
    return { kind = "text", size = "s", bold = true, ink = "dark", text = text, before = SECTION_BEFORE }
end
local OBSERVED = {
    { key = "vpip", label = "ui.observed.vpip", format = common.percent },
    { key = "pfr", label = "ui.observed.pfr", format = common.percent },
    { key = "af", label = "ui.observed.af", format = function(value) return common.decimal(value, 1) end },
    { key = "wtsd", label = "ui.observed.wtsd", format = common.percent },
}

function character_model.initial()
    return {}
end

local function record_blocks(t, record)
    local result = record.net == 0 and t("ui.character.even") or common.signed_money(record.net)
    return {
        { kind = "fact", label = t("ui.character.hands"), value = common.count(t, "ui.count.hands", record.hands),
            before = 4 },
        { kind = "fact", label = t("ui.character.net"), value = result },
    }
end

local function observed_blocks(t, observed)
    local blocks = {
        section(t("ui.character.observed")),
        { kind = "fact", label = t("ui.observed.hands"), value = tostring(observed.hands), before = 4 },
    }
    if observed.hands == 0 then
        blocks[#blocks + 1] = { kind = "text", text = t("ui.observed.none"), size = "s", before = 4 }
        return blocks
    end
    for _, field in ipairs(OBSERVED) do
        blocks[#blocks + 1] = { kind = "fact", label = t(field.label), value = field.format(observed[field.key]) }
    end
    if observed.hands < SMALL_SAMPLE then
        blocks[#blocks + 1] = { kind = "text", text = t("ui.observed.small"), size = "s", before = 4, max_lines = 2 }
    end
    return blocks
end

function character_model.page(_, data, t)
    local character = data.character
    local blocks = {
        { kind = "heading", text = character.name, portrait = character.id },
        { kind = "fact", label = t("ui.character.age"), value = t("ui.character.years", { n = character.age }),
            before = 4 },
        { kind = "fact", label = t("ui.character.origin"), value = character.origin },
        { kind = "text", text = character.bio, max_lines = BIO_LINES, before = 12 },
        section(t("ui.character.record")),
    }
    for _, block in ipairs(record_blocks(t, data.record or { hands = 0, net = 0 })) do blocks[#blocks + 1] = block end
    for _, block in ipairs(observed_blocks(t, data.observed or { hands = 0 })) do blocks[#blocks + 1] = block end
    return { id = "character", back = true, blocks = blocks }
end

return character_model
