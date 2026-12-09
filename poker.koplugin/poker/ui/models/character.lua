local common = require("poker/ui/models/common")
local style = require("poker/ui/models/style")

local character_model = {}

local BIO_LINES = 6
local DIFFICULTIES = { easy = "ui.difficulty.easy", normal = "ui.difficulty.normal", hard = "ui.difficulty.hard" }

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

function character_model.page(_, data, t)
    local character = data.character
    local blocks = {
        { kind = "heading", text = character.nickname, sub = character.name },
        { kind = "fact", label = t("ui.character.age"), value = t("ui.character.years", { n = character.age }),
            before = 4 },
        { kind = "fact", label = t("ui.character.origin"), value = character.origin },
        { kind = "text", text = character.bio, max_lines = BIO_LINES, before = 12 },
        { kind = "text", size = "s", ink = "dark", text = t("ui.character.style"), before = 14 },
        { kind = "text", text = style.words(t, data.profile), max_lines = 3 },
        { kind = "fact", label = t("ui.character.difficulty"), value = t(DIFFICULTIES[character.difficulty]),
            before = 10 },
        { kind = "text", size = "s", ink = "dark", text = t("ui.character.record"), before = 14 },
    }
    for _, block in ipairs(record_blocks(t, data.record or { hands = 0, net = 0 })) do blocks[#blocks + 1] = block end
    return { id = "character", back = true, blocks = blocks }
end

return character_model
