local UIManager = require("ui/uimanager")
local logger = require("logger")

local guard = require("poker/ui/guard")
local menu = require("poker/ui/table_app/menu")
local presenter = require("poker/ui/presenter")
local TableScreen = require("poker/ui/screens/table_screen")
local timers = require("poker/ui/table_app/timers")
local util = require("poker/core/util")

local TableApp = {}
TableApp.__index = TableApp

for _, methods in ipairs({ menu, timers }) do
    for name, method in pairs(methods) do TableApp[name] = method end
end

function TableApp:model_of(frame)
    return presenter.table_model(frame.session, frame.state, {
        t = self.t, coach = self.preferences.coach, amounts = self.preferences.amounts,
        show_thinking = self.preferences.pause,
    }, frame.turn)
end

-- After a failed step the table is rebuilt from the last save, because the run in memory may be half way
-- through an action that was never stored.
function TableApp:guarded(step)
    local ok = guard.call(self.t, step)
    if not ok then self:recover() end
    return ok
end

function TableApp:restore()
    local run = self.game:resume()
    if not run then return false end
    self.source:rebind(run)
    self:show(self.source:open(), "full")
    return true
end

function TableApp:recover()
    self:cancel_timer()
    local ok, restored = guard.call(self.t, function() return self:restore() end)
    if not ok then return self:leave() end
    if restored then return end
    UIManager:close(self.screen)
    guard.call(self.t, self.on_leave)
end

function TableApp:present(frame, kind)
    self.frame = frame
    self.screen:show_model(self:model_of(frame), kind)
end

function TableApp:warn_if_unsaved()
    if not self.game.save_error or self.warned then return end
    self.warned = true
    guard.say(self.t, "ui.app.save_failed")
end

function TableApp:show(frame, kind)
    local over = frame.state.to_act == nil
    self:present(frame, kind)
    if over then self:schedule_review() else self:schedule_rivals(frame) end
    self:schedule_advice(frame)
    self:warn_if_unsaved()
end

function TableApp:advance()
    self:show(self.source:advance(), "batch")
end

function TableApp:submit(action)
    self:guarded(function()
        local frame, err = self.source:human_act(action)
        if not frame then
            logger.warn("Poker: action rejected", err and err.code)
            self.screen:unlock()
            return
        end
        self:show(frame, "batch")
    end)
end

function TableApp:next_hand()
    self:guarded(function()
        if self.source:is_over() then return self:leave() end
        local frame, err = self.source:next_hand()
        if not frame then
            logger.warn("Poker: no next hand", err and err.code)
            return self:recover()
        end
        self:show(frame, "hand_start")
    end)
end

-- The next screen opens before this one closes, so the display never turns back to the reader's orientation
-- in between.
function TableApp:leave()
    if self.menu then
        self.menu.close()
        self.menu = nil
    end
    local ok, last = guard.call(self.t, function() return self.source:leave() end)
    if ok and not last then
        guard.say(self.t, "ui.app.save_failed")
        self:guarded(function() self:show(self.source:open(), "batch") end)
        return
    end
    if ok then guard.call(self.t, self.on_leave, last) end
    UIManager:close(self.screen)
end

local function bind(self, handler)
    return function(...) handler(self, ...) end
end

local function screen_handlers(self)
    return {
        on_submit = bind(self, self.submit),
        on_next_hand = bind(self, self.next_hand),
        on_menu = bind(self, self.open_menu),
        on_back = bind(self, self.open_menu),
        on_suspend = bind(self, self.suspend_timer),
        on_resume = bind(self, self.resume_timer),
        on_closed = bind(self, self.closed),
        on_error = function(err) guard.report(self.t, err) end,
    }
end

function TableApp.start(options)
    local self = setmetatable({
        source = options.source, game = options.game, t = options.t, on_leave = options.on_leave, alive = true,
        preferences = options.game:preferences(),
    }, TableApp)
    self.frame = self.source:open()
    self.screen = TableScreen:new(util.merge(screen_handlers(self), { model = self:model_of(self.frame) }))
    UIManager:show(self.screen)
    if self.frame.state.to_act == nil then self:schedule_review() else self:schedule_rivals(self.frame) end
    self:schedule_advice(self.frame)
    return self
end

return TableApp
