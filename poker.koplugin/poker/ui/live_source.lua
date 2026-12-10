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
-- With options.defer_advice a frame leaves the advice out and says it is pending, so the screen can paint
-- the turn first and ask for the advice with `advise` afterwards.
function live_source.new(run, coach_on, options)
    return setmetatable({ run = run, coach_on = coach_on, defer_advice = options and options.defer_advice },
        LiveSource)
end

function LiveSource:frame(events)
    local run = self.run
    local legal = run:legal()
    local wants_advice = legal ~= nil and self.coach_on()
    return {
        session = run:describe(),
        state = run.hand,
        turn = {
            legal = legal,
            advice = wants_advice and not self.defer_advice and run:advice() or nil,
            advice_pending = wants_advice and self.defer_advice or nil,
            pending_events = public_events(events),
            session_over = run:hand_finished() and run:is_over(),
        },
    }
end

function LiveSource:advise(frame)
    local turn = {}
    for key, value in pairs(frame.turn) do turn[key] = value end
    turn.advice, turn.advice_pending = self.run:advice(), nil
    return { session = frame.session, state = frame.state, turn = turn }
end

function LiveSource:rebind(run)
    self.run = run
end

function LiveSource:open()
    return self:frame({})
end

-- A failed save still moves the table, so the screen shows the move and the app warns about the save.
function LiveSource:human_act(action)
    local events, err, moved = self.run:human_act(action)
    if not (events or moved) then return nil, err end
    return self:frame(events or moved)
end

function LiveSource:advance()
    local events, _, moved = self.run:advance()
    return self:frame(events or moved)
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

function LiveSource:flush()
    return self.run:flush()
end

function LiveSource:leave()
    return self.run.game:close_table(self.run)
end

return live_source
