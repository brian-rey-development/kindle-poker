local format = require("poker/ui/format")
local stage_goal = require("poker/career/stage_goal")

local stage = {}

local function requirement(t, goal)
    if goal.kind == "reputation" then
        return t("ui.home.required_reputation", { points = format.chips(goal.need) })
    end
    return t("ui.home.required_bankroll", { amount = format.money(goal.need) })
end

function stage.bar(t, data)
    local goal = stage_goal.of(data.career, data.venues)
    if not goal then
        return { kind = "segments", label = t("ui.home.top_stage"), value_text = format.percent(1), ratio = 1 }
    end
    return { kind = "segments", ratio = goal.ratio, value_text = format.percent(goal.ratio),
        label = t("ui.home.next_category", { stage = t("ui.stage." .. goal.stage_id) }),
        note = requirement(t, goal) }
end

return stage
