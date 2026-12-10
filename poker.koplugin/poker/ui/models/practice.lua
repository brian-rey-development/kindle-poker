local common = require("poker/ui/models/common")
local words = require("poker/ui/models/academy_words")

-- Every skill, each one tap away from its next exercise. data is { skills = { { family, rating, done } } }.
local practice = { refresh_on_return = true }

function practice.initial()
    return {}
end

local function row_of(t, skill)
    return {
        kind = "chevron_row", title = words.family(t, skill.family),
        subtitle = t("ui.academy.about." .. skill.family),
        value = skill.done > 0 and tostring(skill.rating) or t("ui.academy.fresh"),
        go = common.go("puzzle", { mode = "skill", family = skill.family }),
    }
end

function practice.page(_, data, t)
    local blocks = { { kind = "heading", text = t("ui.academy.practice"), sub = t("ui.academy.practice_sub") } }
    for _, skill in ipairs(data.skills) do blocks[#blocks + 1] = row_of(t, skill) end
    return { id = "practice", back = true, blocks = blocks }
end

return practice
