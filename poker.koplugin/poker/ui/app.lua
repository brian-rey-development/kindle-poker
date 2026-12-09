local i18n = require("poker/i18n/init")

local clock = require("poker/platform/clock")
local drills = require("poker/coach/drills")
local game = require("poker/play/game")
local gateway = require("poker/ui/gateway")
local guard = require("poker/ui/guard")
local hub = require("poker/ui/hub")
local library = require("poker/ai/library")
local live_source = require("poker/ui/live_source")
local metrics = require("poker/stats/metrics")
local rng = require("poker/core/rng")
local storage = require("poker/platform/storage")
local TableApp = require("poker/ui/table_app")
local venues = require("poker/career/venues")

local App = {}
App.__index = App

local SEED_STEP = 104729
local HOME = "home"

local function translator()
    return i18n.new(i18n.language_from(G_reader_settings:readSetting("language")))
end

local function language()
    return i18n.language_from(G_reader_settings:readSetting("language"))
end

local function fresh_seed()
    return os.time() % 2147483647
end

function App:gateway()
    local seed = fresh_seed()
    return gateway.new({
        game = self.game, library = library, venues = venues, drills = drills, metrics = metrics, t = self.t,
        language = language(), new_rng = function()
            seed = seed + SEED_STEP
            return rng.new(seed)
        end,
    })
end

function App:show_hub(start)
    local function open(name)
        return hub.open({
            gateway = self:gateway(), t = self.t, start = name,
            on_exit = function(result) self:hub_exited(result) end,
        })
    end
    local screen, err = open(start)
    screen = screen or open(HOME)
    if not screen then error(err and err.code or "hub") end
end

function App:default_start()
    return self.game:is_over() and "career_over" or HOME
end

function App:play(run)
    local current = self.game
    TableApp.start({
        source = live_source.new(run, function() return current:preferences().coach end),
        game = current, t = self.t,
        on_leave = function() self:show_hub("session_end") end,
    })
end

function App:sit(request)
    local run = self.game:sit(request.venue_id, request.amount)
    if run then return self:play(run) end
    guard.say(self.t, "ui.app.cannot_sit")
    self:show_hub(HOME)
end

function App:resume()
    local run, err = self.game:resume()
    if run then return self:play(run) end
    local ended = err and err.code == "session_over"
    guard.say(self.t, ended and "ui.app.table_closed" or "ui.app.table_lost")
    self:show_hub(ended and "session_end" or HOME)
end

function App:hub_exited(result)
    if not result then return end
    guard.call(self.t, function()
        if result.sit then return self:sit(result.sit) end
        if result.resume then return self:resume() end
    end)
end

function App.open()
    local self = setmetatable({ t = translator() }, App)
    self.game = game.new({ storage = storage, clock = clock, now = os.time, seed = fresh_seed })
    self:show_hub(self:default_start())
    if self.game.save_error then guard.say(self.t, "ui.app.save_failed") end
    return self
end

return App
