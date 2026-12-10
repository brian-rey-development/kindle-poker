local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local words = require("poker/ui/models/academy_words")

-- The front page. data is { streak, solved, next = { kind, ... }, skills, due, waiting,
-- modules = { { module, read, total, passed, open } } }.
local academy = { refresh_on_return = true }

local GAP = build.GAP

function academy.initial()
    return {}
end

local NEXT = {
    review = function(t, next)
        return common.count(t, "ui.academy.next_review", next.count), common.go("puzzle", { mode = "review" })
    end,
    lesson = function(t, next)
        return words.say(t, next.title), common.go("lesson", { module = next.module, number = next.number })
    end,
    exam = function(t, next)
        return t("ui.academy.next_exam"), common.go("module", { module = next.module })
    end,
    skill = function(t, next)
        return words.family(t, next.family), common.go("puzzle", { mode = "skill", family = next.family })
    end,
}

local function follow_button(t, next)
    if not next then return nil end
    local detail, go = NEXT[next.kind](t, next)
    return { kind = "button", style = "filled", label = t("ui.academy.follow"), detail = detail, go = go,
        before = GAP.PARAGRAPH }
end

local function row(title, subtitle, value, go)
    return { kind = "chevron_row", title = title, subtitle = subtitle, value = value, go = go }
end

local function module_row(t, entry)
    local title = t("ui.academy.module." .. entry.module)
    if not entry.open then
        return { kind = "chevron_row", title = title, subtitle = t("ui.academy.module_locked"), dim = true }
    end
    local value = entry.passed and t("ui.academy.passed")
        or t("ui.academy.of", { n = entry.read, total = entry.total })
    return row(title, t("ui.academy.module_about." .. entry.module), value,
        common.go("module", { module = entry.module }))
end

local function module_rows(t, modules)
    local out = {}
    for index, entry in ipairs(modules) do out[index] = module_row(t, entry) end
    return out
end

local function review_row(t, data)
    if data.due > 0 then
        return row(t("ui.academy.review"), t("ui.academy.review_about"), tostring(data.due),
            common.go("puzzle", { mode = "review" }))
    end
    local about = data.waiting > 0 and common.count(t, "ui.academy.review_waiting", data.waiting)
        or t("ui.academy.review_empty")
    return { kind = "chevron_row", title = t("ui.academy.review"), subtitle = about, dim = true }
end

function academy.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.academy.title"),
            sub = t("ui.academy.sub", { solved = data.solved, streak = data.streak }) },
    }
    blocks[#blocks + 1] = follow_button(t, data.next)
    common.append(blocks, module_rows(t, data.modules), {
        row(t("ui.academy.practice"), t("ui.academy.practice_about"), tostring(data.skills), common.go("practice")),
        review_row(t, data),
        row(t("ui.academy.profile"), t("ui.academy.profile_about"), nil, common.go("profile")),
    })
    return { id = "academy", back = true, blocks = blocks }
end

return academy
