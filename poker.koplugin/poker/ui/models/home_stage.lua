local common = require("poker/ui/models/common")
local format = require("poker/ui/format")

local stage = {}

function stage.bar(t, data)
    local goal = data.goal
    if not goal then
        return { kind = "segments", label = t("ui.home.top_stage"), value_text = format.percent(1), ratio = 1 }
    end
    return { kind = "segments", ratio = goal.ratio, value_text = format.percent(goal.ratio),
        label = t("ui.home.next_category", { stage = t("ui.stage." .. goal.stage_id) }),
        note = common.requirement(t, "ui.home.required_", goal) }
end

return stage
