local live_source = {}

local LiveSource = {}
LiveSource.__index = LiveSource

-- A bot's reason for an action is for the engine log only, so no screen ever receives it.
local function public_events(events)
    local out = {}
    for index, event in ipairs(events) do
        local copy = {}
        for key, value in pairs(event) do
            if key ~= "reason" then copy[key] = value end
        end
        out[index] = copy
    end
    return out
end

-- Gives the table screen what it needs from a running table, as frames it can present.
-- coach_on is asked on every turn, so the live coach only costs time while it is switched on.
function live_source.new(run, coach_on)
    return setmetatable({ run = run, coach_on = coach_on }, LiveSource)
end

function LiveSource:frame(events)
    local run = self.run
    local legal = run:legal()
    return {
        session = run:describe(),
        state = run.hand,
        turn = {
            legal = legal,
            advice = legal and self.coach_on() and run:advice() or nil,
            pending_events = public_events(events),
            session_over = run:hand_finished() and run:is_over(),
        },
    }
end

function LiveSource:rebind(run)
    self.run = run
end

function LiveSource:open()
    return self:frame({})
end

function LiveSource:human_act(action)
    local events, err = self.run:human_act(action)
    if not events then return nil, err end
    return self:frame(events)
end

function LiveSource:advance()
    return self:frame(self.run:advance())
end

function LiveSource:next_hand()
    local events, err = self.run:next_hand()
    if not events then return nil, err end
    return self:frame(events)
end

function LiveSource:review()
    self.run:annotate(true)
end

function LiveSource:is_over()
    return self.run:is_over()
end

function LiveSource:leave()
    return self.run.game:close_table(self.run)
end

return live_source
