local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local character_model = {}

local BIO_LINES = 6
local SMALL_SAMPLE = 30
local GAP = build.GAP
local OBSERVED = { "vpip", "pfr", "af", "wtsd" }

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

-- One number about the opponent with a line that says what it means, kept on the same page.
local function observed_stat(t, observed, key)
    local fact = build.fact(t("ui.observed." .. key), format.metric(key, observed[key]), GAP.STEP)
    fact.keep_next = true
    return { fact, build.small(t("ui.observed.about." .. key), GAP.NONE) }
end

local function observed_blocks(t, observed)
    local blocks = {
        build.section(t("ui.character.observed"), GAP.SECTION),
        build.fact(t("ui.observed.hands"), format.chips(observed.hands), GAP.TIGHT),
    }
    if observed.hands == 0 then
        blocks[#blocks + 1] = build.text(t("ui.observed.none"), GAP.TIGHT, { size = "s" })
        return blocks
    end
    for _, key in ipairs(OBSERVED) do common.append(blocks, observed_stat(t, observed, key)) end
    if observed.hands < SMALL_SAMPLE then
        blocks[#blocks + 1] = build.text(t("ui.observed.small"), GAP.PARAGRAPH, { size = "s", max_lines = 2 })
    end
    return blocks
end

function character_model.page(_, data, t)
    local character = data.character
    local blocks = {
        { kind = "heading", text = character.name, portrait = character.id },
        build.fact(t("ui.character.age"), t("ui.character.years", { n = character.age }), GAP.TIGHT),
        build.fact(t("ui.character.origin"), character.origin),
        build.text(character.bio, GAP.PARAGRAPH, { max_lines = BIO_LINES }),
        build.section(t("ui.character.record"), GAP.SECTION),
    }
    common.append(blocks, record_blocks(t, data.record or { hands = 0, net = 0 }),
        observed_blocks(t, data.observed or { hands = 0 }))
    return { id = "character", back = true, blocks = blocks }
end

return character_model
