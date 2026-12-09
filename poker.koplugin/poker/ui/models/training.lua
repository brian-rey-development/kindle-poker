local common = require("poker/ui/models/common")

local training = {}

local KINDS = { "pot_odds", "preflop_open", "best_hand", "equity_guess" }

training.KINDS = KINDS

function training.initial()
    return {}
end

local function progress_text(t, progress)
    if not progress or progress.done == 0 then return nil end
    return t("ui.train.progress", { correct = progress.correct, done = progress.done })
end

local function row_of(t, kind, progress)
    return {
        kind = "row", title = t("ui.train.kind." .. kind), detail = t("ui.train.about." .. kind),
        trail = progress_text(t, progress and progress[kind]), go = common.go("drill", { kind = kind }),
    }
end

function training.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.train.title"), sub = t("ui.train.sub") },
    }
    for _, kind in ipairs(KINDS) do blocks[#blocks + 1] = row_of(t, kind, data.progress) end
    return { id = "training", back = true, blocks = blocks }
end

return training
