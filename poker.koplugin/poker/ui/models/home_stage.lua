local access = require("poker/career/access")
local format = require("poker/ui/format")
local stages = require("poker/career/stages")
local state = require("poker/career/state")

local stage = {}

local function gate_venue(venues, stage_id)
    local gate
    for _, venue in ipairs(venues) do
        if venue.stage == stage_id and (not gate or venue.unlock_bankroll < gate.unlock_bankroll) then gate = venue end
    end
    return gate
end

local function binding_blocker(career, venue)
    local binding
    for _, blocker in ipairs(access.blockers(career, venue, state.worth(career))) do
        local ratio = blocker.have and blocker.have / blocker.need
        if ratio and (not binding or ratio < binding.ratio) then
            binding = { kind = blocker.kind, need = blocker.need, ratio = ratio }
        end
    end
    return binding
end

local function requirement(t, blocker)
    if blocker.kind == "reputation" then
        return t("ui.home.required_reputation", { points = format.chips(blocker.need) })
    end
    return t("ui.home.required_bankroll", { amount = format.money(blocker.need) })
end

function stage.bar(t, data)
    local career = data.career
    local following = stages.next(career.peak_bankroll)
    local gate = following and gate_venue(data.venues, following.id)
    local blocker = gate and binding_blocker(career, gate)
    if not blocker then
        return { kind = "segments", label = t("ui.home.top_stage"), value_text = format.percent(1), ratio = 1 }
    end
    return { kind = "segments", ratio = blocker.ratio, value_text = format.percent(blocker.ratio),
        label = t("ui.home.next_category", { stage = t("ui.stage." .. following.id) }),
        note = requirement(t, blocker) }
end

return stage
