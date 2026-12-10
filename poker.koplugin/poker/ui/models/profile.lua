local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local progress = require("poker/academy/progress")
local util = require("poker/core/util")
local words = require("poker/ui/models/academy_words")

-- How good the player is at each skill and why they miss. data is { skills = { { family, rating, done,
-- correct } }, mistakes = { { cause, count } }, weakest }.
local profile = { refresh_on_return = true }

local GAP = build.GAP
local BAR_HIGH = 1600

function profile.initial()
    return {}
end

local function skill_bar(t, skill)
    local tried = skill.done > 0
    return {
        kind = "bar", label = words.family(t, skill.family),
        value_text = tried and tostring(skill.rating) or t("ui.academy.fresh"),
        ratio = tried and util.clamp((skill.rating - progress.FLOOR_RATING) / (BAR_HIGH - progress.FLOOR_RATING), 0, 1)
            or 0,
        note = tried and t("ui.academy.accuracy",
            { share = format.percent(skill.correct / skill.done), done = skill.done }) or nil,
        before = GAP.STEP,
    }
end

local function advice(t, data)
    if not data.weakest then return nil end
    return {
        kind = "button", style = "filled", label = t("ui.academy.train"),
        detail = words.family(t, data.weakest),
        go = common.go("puzzle", { mode = "skill", family = data.weakest }), before = GAP.PARAGRAPH,
    }
end

local function mistake_blocks(t, mistakes)
    if #mistakes == 0 then return {} end
    local out = { build.subhead(t("ui.academy.mistakes"), GAP.SECTION) }
    for _, entry in ipairs(mistakes) do
        out[#out + 1] = build.fact(t("ui.academy.mistake." .. entry.cause), tostring(entry.count), GAP.STEP)
    end
    return out
end

function profile.page(_, data, t)
    local blocks = { { kind = "heading", text = t("ui.academy.profile"), sub = t("ui.academy.profile_about") } }
    blocks[#blocks + 1] = advice(t, data)
    common.append(blocks, mistake_blocks(t, data.mistakes))
    blocks[#blocks + 1] = build.subhead(t("ui.academy.skills"), GAP.SECTION)
    for _, skill in ipairs(data.skills) do blocks[#blocks + 1] = skill_bar(t, skill) end
    return { id = "profile", back = true, blocks = blocks }
end

return profile
