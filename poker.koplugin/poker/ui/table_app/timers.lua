local UIManager = require("ui/uimanager")

local session = require("poker/core/engine/session")

local Timers = {}

local HERO_SEAT = session.HUMAN_SEAT
local PAUSE_SECONDS = 0.45

local function rivals_to_move(frame)
    local to_act = frame.state.to_act
    return to_act ~= nil and to_act ~= HERO_SEAT
end

-- tickAfterNext returns a wrapper that is queued before the timer itself, so both have to be unscheduled.
function Timers:unschedule_timer()
    UIManager:unschedule(self.timer)
    if self.timer_handle then UIManager:unschedule(self.timer_handle) end
    self.timer_handle = nil
end

function Timers:cancel_timer()
    if not self.timer then return end
    self:unschedule_timer()
    self.timer, self.timer_waiting = nil, false
end

function Timers:schedule_rivals(frame)
    if not rivals_to_move(frame) then return end
    local timer
    timer = function()
        if not self.alive or self.timer ~= timer then return end
        self.timer, self.timer_handle = nil, nil
        self:guarded(function() self:advance() end)
    end
    self.timer = timer
    if self.screen.asleep then
        self.timer_waiting = true
        return
    end
    if self.preferences.pause then
        UIManager:scheduleIn(PAUSE_SECONDS, timer)
    else
        self.timer_handle = UIManager:tickAfterNext(timer)
    end
end

-- The review is slow, so it waits until the finished hand is on the screen.
function Timers:schedule_review()
    UIManager:tickAfterNext(function()
        if not self.alive then return end
        self:guarded(function() self.source:review() end)
    end)
end

-- The advice takes a while to work out, so the turn is on the screen before it starts and only the coach
-- zone is painted again when it is ready.
function Timers:schedule_advice(frame)
    if not frame.turn.advice_pending then return end
    UIManager:tickAfterNext(function()
        if not self.alive or self.frame ~= frame then return end
        self:guarded(function()
            self.frame = self.source:advise(frame)
            self.screen:show_advice(self:model_of(self.frame))
        end)
    end)
end

-- A finished hand is reviewed and a running one waits for the rivals. Either may still owe the advice.
function Timers:schedule(frame)
    if frame.state.to_act == nil then self:schedule_review() else self:schedule_rivals(frame) end
    self:schedule_advice(frame)
end

function Timers:suspend_timer()
    self:guarded(function() self.source:flush() end)
    if not self.timer then return end
    self:unschedule_timer()
    self.timer_waiting = true
end

-- Waking the Kindle also asks to resume, and the rivals must not move while the hands cover the table.
function Timers:resume_timer()
    if self.covered or not (self.timer and self.timer_waiting) then return end
    self.timer_waiting = false
    UIManager:scheduleIn(0, self.timer)
end

function Timers:closed()
    self.alive = false
    self:cancel_timer()
end

return Timers
