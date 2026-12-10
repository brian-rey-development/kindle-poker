local i18n = require("poker/i18n/init")

local budget = require("poker/ai/budget")
local clock = require("poker/platform/clock")
local dataset = require("poker/academy/dataset")
local format = require("poker/ui/format")
local game = require("poker/play/game")
local gateway = require("poker/ui/gateway")
local guard = require("poker/ui/guard")
local hub = require("poker/ui/hub")
local ko_canvas = require("poker/ui/draw/ko_canvas")
local language = require("poker/platform/language")
local library = require("poker/ai/library")
local live_source = require("poker/ui/live_source")
local metrics = require("poker/stats/metrics")
local rng = require("poker/core/rng")
local staking = require("poker/career/staking")
local TableApp = require("poker/ui/table_app")
local venues = require("poker/career/venues")

local App = {}
App.__index = App

local SEED_STEP = 104729
local HOME = "home"

local function fresh_seed()
    return os.time() % budget.SEED_SPACE
end

local function platform_env()
    return {
        storage = require("poker/platform/storage"), clock = clock,
        seed = fresh_seed, koreader_language = language.koreader(),
    }
end

function App:gateway()
    local seed = fresh_seed()
    return gateway.new({
        game = self.game, library = library, venues = venues, metrics = metrics, t = self.t,
        language = self.language, academy = dataset.new(), today = self.today,
        new_rng = function()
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

local function needs_welcome(current)
    local career = current:career()
    return career.hands == 0 and career.day == 1 and current:preferences().welcomed == false
end

function App:default_start()
    if self.game:is_over() then return "career_over" end
    if staking.is_offered(self.game:career()) then return "stake" end
    return needs_welcome(self.game) and "welcome" or HOME
end

-- The hands of this table, shown over it. on_close runs when the player goes back.
function App:show_hands(run_id, on_close)
    return hub.open({
        gateway = self:gateway(), t = self.t, start = "history", args = { run_id = run_id }, on_exit = on_close,
    })
end

function App:play(run)
    local current = self.game
    TableApp.start({
        source = live_source.new(run, function() return current:preferences().coach end),
        game = current, t = self.t,
        on_leave = function() self:show_hub("session_end") end,
        open_hands = function(on_close) return self:show_hands(run.run_id, on_close) end,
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

-- The language is picked once the game has loaded its preferences. Text caches hold strings of the old language.
function App:apply_language()
    local preference = self.game:preferences().language
    language.use(preference)
    self.language = i18n.resolve(preference, self.koreader_language)
    format.set_language(self.language)
    self.t = i18n.new(self.language)
    ko_canvas.clear_cache()
end

function App:hub_exited(result)
    if not result then return ko_canvas.release() end
    guard.call(self.t, function()
        if result.language_changed then
            self:apply_language()
            return self:show_hub("settings")
        end
        if result.sit then return self:sit(result.sit) end
        if result.resume then return self:resume() end
    end)
end

-- env carries the storage, the clock and the language, so the same code runs on the device and in the specs.
function App.open(env)
    env = env or platform_env()
    local self = setmetatable({ koreader_language = env.koreader_language, today = env.today or clock.today }, App)
    self.game = assert(game.new({ storage = env.storage, clock = env.clock, seed = env.seed }))
    self:apply_language()
    self:show_hub(self:default_start())
    if self.game.recovered_from_damage and self.game:recovered_from_damage() then
        guard.say(self.t, "ui.app.recovered")
    end
    if self.game.save_error then guard.say(self.t, "ui.app.save_failed") end
    return self
end

return App
