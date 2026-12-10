local UIManager = require("ui/uimanager")
local logger = require("logger")

local guard = require("poker/ui/guard")
local list_screen = require("poker/ui/screens/list_screen")
local presenter = require("poker/ui/presenter")
local session = require("poker/core/engine/session")
local TableScreen = require("poker/ui/screens/table_screen")
local util = require("poker/core/util")

local TableApp = {}
TableApp.__index = TableApp

local HERO_SEAT = session.HUMAN_SEAT
local PAUSE_SECONDS = 0.45

local function rivals_to_move(frame)
    local to_act = frame.state.to_act
    return to_act ~= nil and to_act ~= HERO_SEAT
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

-- tickAfterNext returns a wrapper that is queued before the timer itself, so both have to be unscheduled.
function TableApp:unschedule_timer()
    UIManager:unschedule(self.timer)
    if self.timer_handle then UIManager:unschedule(self.timer_handle) end
    self.timer_handle = nil
end

function TableApp:cancel_timer()
    if not self.timer then return end
    self:unschedule_timer()
    self.timer, self.timer_waiting = nil, false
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

function TableApp:menu_action(step)
    return function() guard.call(self.t, step) end
end

function TableApp:present(frame, kind)
    self.frame = frame
    self.screen:show_model(self:model_of(frame), kind)
end

function TableApp:schedule_rivals(frame)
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
function TableApp:schedule_review()
    UIManager:tickAfterNext(function()
        if not self.alive then return end
        self:guarded(function() self.source:review() end)
    end)
end

-- The advice takes a while to work out, so the turn is on the screen before it starts and only the coach
-- zone is painted again when it is ready.
function TableApp:schedule_advice(frame)
    if not frame.turn.advice_pending then return end
    UIManager:tickAfterNext(function()
        if not self.alive or self.frame ~= frame then return end
        self:guarded(function()
            self.frame = self.source:advise(frame)
            self.screen:show_advice(self:model_of(self.frame))
        end)
    end)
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
        local frame = self.source:next_hand()
        if not frame then return self:leave() end
        self:show(frame, "hand_start")
    end)
end

function TableApp:suspend_timer()
    self:guarded(function() self.source:flush() end)
    if not self.timer then return end
    self:unschedule_timer()
    self.timer_waiting = true
end

function TableApp:resume_timer()
    if not (self.timer and self.timer_waiting) then return end
    self.timer_waiting = false
    UIManager:scheduleIn(0, self.timer)
end

function TableApp:closed()
    self.alive = false
    self:cancel_timer()
end

function TableApp:toggle(key)
    local current = self.preferences[key]
    if key == "amounts" then
        self.preferences.amounts = current == "money" and "chips" or "money"
    else
        self.preferences[key] = not current
    end
    self.game:set_preference(key, self.preferences[key])
    self.menu.set_items(self:menu_items())
end

function TableApp:on_off(value)
    return self.t(value and "ui.menu.on" or "ui.menu.off")
end

function TableApp:settings_items()
    local t = self.t
    local amounts = self.preferences.amounts == "money" and "ui.menu.amounts_money" or "ui.menu.amounts_chips"
    return {
        { text = t("ui.menu.coach"), mandatory = self:on_off(self.preferences.coach),
            callback = self:menu_action(function() self:toggle("coach") end) },
        { text = t("ui.menu.amounts"), mandatory = t(amounts),
            callback = self:menu_action(function() self:toggle("amounts") end) },
        { text = t("ui.menu.pause"), mandatory = self:on_off(self.preferences.pause),
            callback = self:menu_action(function() self:toggle("pause") end) },
        { text = t("ui.menu.resume"), callback = self:menu_action(function() self:close_menu() end) },
    }
end

-- Leaving a tournament that is still running forfeits the entry, so the menu asks twice.
function TableApp:forfeits_on_leave()
    return self.frame.session.field ~= nil and not self.source:is_over()
end

function TableApp:ask_to_leave()
    self.confirming_leave = true
    self.menu.set_items(self:menu_items())
end

function TableApp:leave_confirmation_items()
    local t = self.t
    return {
        { text = t("ui.menu.leave_warning"), dim = true, select_enabled = false },
        { text = t("ui.menu.leave_confirm"), callback = function() self:leave() end },
        { text = t("ui.menu.resume"), callback = self:menu_action(function() self:close_menu() end) },
    }
end

function TableApp:menu_items()
    if self.confirming_leave then return self:leave_confirmation_items() end
    local items = self:settings_items()
    local forfeits = self:forfeits_on_leave()
    items[#items + 1] = { text = self.t("ui.menu.leave"),
        callback = forfeits and self:menu_action(function() self:ask_to_leave() end) or function() self:leave() end }
    return items
end

function TableApp:menu_closed()
    self.menu, self.confirming_leave = nil, false
    self:guarded(function() self.screen:show_model(self:model_of(self.frame), "full") end)
end

function TableApp:open_menu()
    if self.menu then return end
    guard.call(self.t, function()
        self.menu = list_screen.show({
            title = self.t("ui.menu.title"), items = self:menu_items(), on_close = function() self:menu_closed() end,
        })
    end)
end

function TableApp:close_menu()
    if not self.menu then return end
    self.menu.close()
    self:menu_closed()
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
