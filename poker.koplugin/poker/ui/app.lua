local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local logger = require("logger")

local demo_source = require("poker/ui/demo_source")
local i18n = require("poker/i18n/init")
local list_screen = require("poker/ui/screens/list_screen")
local presenter = require("poker/ui/presenter")
local storage = require("poker/platform/storage")
local TableScreen = require("poker/ui/screens/table_screen")

local App = {}
App.__index = App

local HERO_SEAT = 1
local PAUSE_SECONDS = 0.45
local SETTINGS_NAME = "settings"
local PREFERENCES_KEY = "ui"
local DEFAULT_PREFERENCES = { coach = false, amounts = "money", pause = true }
local DEMO_PREFERENCES = { coach = true, amounts = "money", pause = true }

local function load_preferences(defaults)
    local stored = storage.load(SETTINGS_NAME) or {}
    local saved = stored[PREFERENCES_KEY] or {}
    local out = {}
    for key, value in pairs(defaults) do
        if saved[key] ~= nil then out[key] = saved[key] else out[key] = value end
    end
    return out
end

local function save_preferences(preferences)
    local stored = storage.load(SETTINGS_NAME) or {}
    stored[PREFERENCES_KEY] = preferences
    local ok, err = storage.save(SETTINGS_NAME, stored)
    if not ok then logger.warn("Poker: could not save preferences", err and err.code) end
end

local function rivals_to_move(frame)
    local to_act = frame.state.to_act
    return to_act ~= nil and to_act ~= HERO_SEAT
end

function App:model_of(frame)
    return presenter.table_model(frame.session, frame.state, {
        t = self.t, coach = self.preferences.coach, amounts = self.preferences.amounts, demo = self.demo,
    }, frame.turn)
end

function App:guarded(step)
    local ok, err = xpcall(step, debug.traceback)
    if ok then return end
    logger.warn("Poker: step failed", err)
    self.screen:unlock()
    UIManager:show(InfoMessage:new{ text = self.t("ui.app.error") })
end

function App:present(frame, kind)
    self.frame = frame
    self.screen:show_model(self:model_of(frame), kind)
end

function App:schedule_rivals(frame)
    if not rivals_to_move(frame) then return end
    self.timer = function()
        self.timer = nil
        self:guarded(function() self:advance() end)
    end
    UIManager:scheduleIn(self.preferences.pause and PAUSE_SECONDS or 0, self.timer)
end

function App:advance()
    local frame = self.source:advance()
    local hand_over = frame.state.to_act == nil
    self:present(frame, hand_over and "hand_end" or "batch")
    self:schedule_rivals(frame)
end

function App:submit(action)
    self:guarded(function()
        local frame, err = self.source:human_act(action)
        if not frame then
            logger.warn("Poker: action rejected", err and err.code)
            self.screen:unlock()
            return
        end
        self:present(frame, "batch")
        self:schedule_rivals(frame)
    end)
end

function App:next_hand()
    self:guarded(function()
        local frame = self.source:next_hand()
        self:present(frame, "full")
        self:schedule_rivals(frame)
    end)
end

function App:suspend_timer()
    if not self.timer then return end
    UIManager:unschedule(self.timer)
    self.timer_waiting = true
end

function App:resume_timer()
    if not (self.timer and self.timer_waiting) then return end
    self.timer_waiting = false
    UIManager:scheduleIn(0, self.timer)
end

function App:closed()
    if self.timer then
        UIManager:unschedule(self.timer)
        self.timer = nil
    end
    self.source:close()
end

function App:toggle(key)
    local current = self.preferences[key]
    if key == "amounts" then
        self.preferences.amounts = current == "money" and "chips" or "money"
    else
        self.preferences[key] = not current
    end
    save_preferences(self.preferences)
    self.menu.set_items(self:menu_items())
end

function App:on_off(value)
    return self.t(value and "ui.menu.on" or "ui.menu.off")
end

function App:menu_items()
    local t = self.t
    local amounts = self.preferences.amounts == "money" and "ui.menu.amounts_money" or "ui.menu.amounts_chips"
    return {
        { text = t("ui.menu.coach"), mandatory = self:on_off(self.preferences.coach),
            callback = function() self:toggle("coach") end },
        { text = t("ui.menu.amounts"), mandatory = t(amounts), callback = function() self:toggle("amounts") end },
        { text = t("ui.menu.pause"), mandatory = self:on_off(self.preferences.pause),
            callback = function() self:toggle("pause") end },
        { text = t("ui.menu.resume"), callback = function() self:close_menu() end },
        { text = t("ui.menu.leave"), callback = function() self:leave() end },
    }
end

function App:menu_closed()
    self.menu = nil
    self.screen:show_model(self:model_of(self.frame), "full")
end

function App:open_menu()
    if self.menu then return end
    self.menu = list_screen.show({
        title = self.t("ui.menu.title"), items = self:menu_items(), on_close = function() self:menu_closed() end,
    })
end

function App:close_menu()
    if not self.menu then return end
    self.menu.close()
    self:menu_closed()
end

function App:leave()
    if self.menu then
        self.menu.close()
        self.menu = nil
    end
    UIManager:close(self.screen)
end

local function default_translator()
    return i18n.new(i18n.language_from(G_reader_settings:readSetting("language")))
end

function App.start(options)
    local self = setmetatable({
        source = options.source,
        t = options.t or default_translator(),
        demo = options.demo == true,
    }, App)
    self.preferences = load_preferences(self.demo and DEMO_PREFERENCES or DEFAULT_PREFERENCES)
    self.frame = self.source:open()
    self.screen = TableScreen:new{
        model = self:model_of(self.frame),
        on_submit = function(action) self:submit(action) end,
        on_next_hand = function() self:next_hand() end,
        on_menu = function() self:open_menu() end,
        on_back = function() self:open_menu() end,
        on_suspend = function() self:suspend_timer() end,
        on_resume = function() self:resume_timer() end,
        on_closed = function() self:closed() end,
    }
    UIManager:show(self.screen)
    self:schedule_rivals(self.frame)
    return self
end

function App.demo()
    return App.start({ source = demo_source.new(), demo = true })
end

return App
