local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local training = {}

local KINDS = { "pot_odds", "preflop_open", "best_hand", "equity_guess" }
local GAP = build.GAP

function training.initial()
    return {}
end

local function tried(progress, kind)
    local entry = progress[kind]
    if not entry or entry.done == 0 then return nil end
    return entry
end

local function accuracy(entry)
    return entry.correct / entry.done
end

-- A drill never tried comes first, in list order. When all were tried, the least accurate one comes next.
function training.next_kind(progress)
    local best, best_accuracy
    for _, kind in ipairs(KINDS) do
        local entry = tried(progress, kind)
        if not entry then return kind end
        if not best_accuracy or accuracy(entry) < best_accuracy then
            best, best_accuracy = kind, accuracy(entry)
        end
    end
    return best
end

local function progress_fields(t, entry)
    if not entry then return { value = t("ui.training.fresh") } end
    return {
        value = t("ui.train.progress", { correct = entry.correct, done = entry.done }),
        badge = format.percent(accuracy(entry)),
    }
end

local function row_of(t, kind, progress)
    local row = {
        kind = "chevron_row", title = t("ui.train.kind." .. kind), subtitle = t("ui.train.about." .. kind),
        go = common.go("drill", { kind = kind }),
    }
    for key, value in pairs(progress_fields(t, tried(progress, kind))) do row[key] = value end
    return row
end

local function follow_button(t, progress)
    local kind = training.next_kind(progress)
    return {
        kind = "button", style = "filled", label = t("ui.training.follow"),
        detail = t("ui.training.follow_detail", { kind = t("ui.train.kind_inline." .. kind) }),
        go = common.go("drill", { kind = kind }), before = GAP.PARAGRAPH,
    }
end

function training.page(_, data, t)
    local progress = data.progress or {}
    local blocks = {
        { kind = "heading", text = t("ui.train.title"), sub = t("ui.train.sub") },
        follow_button(t, progress),
    }
    for _, kind in ipairs(KINDS) do blocks[#blocks + 1] = row_of(t, kind, progress) end
    return { id = "training", back = true, blocks = blocks }
end

return training
