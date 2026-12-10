local ladder = require("poker/career/ladder")
local stages = require("poker/career/stages")

local stage_goal = {}

local function gate_venue(venues, stage_id)
    local gate
    for _, venue in ipairs(venues) do
        if venue.stage == stage_id and (not gate or venue.unlock_bankroll < gate.unlock_bankroll) then gate = venue end
    end
    return gate
end

local function binding_blocker(career, venue)
    local binding
    for _, blocker in ipairs(ladder.blockers(career, venue)) do
        local ratio = blocker.have and blocker.have / blocker.need
        if ratio and (not binding or ratio < binding.ratio) then
            binding = { kind = blocker.kind, need = blocker.need, ratio = ratio }
        end
    end
    return binding
end

-- What holds the player back from the next stage: its cheapest venue's furthest requirement, as
-- { stage_id, kind, need, ratio }. Nil at the top stage and when no requirement can be measured.
function stage_goal.of(career, venues)
    local following = stages.next(career.peak_bankroll)
    local gate = following and gate_venue(venues, following.id)
    local blocker = gate and binding_blocker(career, gate)
    if not blocker then return nil end
    blocker.stage_id = following.id
    return blocker
end

return stage_goal
