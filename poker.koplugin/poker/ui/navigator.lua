local metrics = require("poker/ui/draw/metrics")
local page_layout = require("poker/ui/page_layout")
local util = require("poker/core/util")

local navigator = {}

local Navigator = {}
Navigator.__index = Navigator


function navigator.labels(t)
    return {
        back = t("ui.nav.back"), prev = t("ui.nav.prev"), next = t("ui.nav.next"),
        counter = function(index, pages) return t("ui.nav.counter", { page = index, pages = pages }) end,
    }
end

function navigator.new(options)
    local self = setmetatable({
        screens = options.screens, gateway = options.gateway, t = options.t, stack = {},
        labels = navigator.labels(options.t),
    }, Navigator)
    local ok, err = self:push(options.start or "home", options.args)
    if not ok then return nil, err end
    return self
end

function Navigator:frame()
    return self.stack[#self.stack]
end

function Navigator:open_frame(name, args)
    local screen = self.screens[name]
    if not screen then return util.fail("unknown_screen", name) end
    local data, err = self.gateway.load(name, args or {})
    if data == nil then return nil, err end
    return { name = name, args = args or {}, screen = screen, data = data, state = screen.initial(args or {}, data),
        index = metrics.FIRST_PAGE }
end

function Navigator:set_frame(depth, name, args)
    local frame, err = self:open_frame(name, args)
    if not frame then return nil, err end
    self.stack[depth] = frame
    self.cached = nil
    return true
end

function Navigator:push(name, args)
    return self:set_frame(#self.stack + 1, name, args)
end

function Navigator:replace(name, args)
    return self:set_frame(#self.stack, name, args)
end

function Navigator:reset(name, args)
    self.stack = {}
    return self:push(name, args)
end

function Navigator:pop()
    if #self.stack <= 1 then return "exit" end
    self.stack[#self.stack] = nil
    self.cached = nil
    if self:frame().screen.refresh_on_return then self:reload() end
    return "screen"
end

function Navigator:page()
    if not self.cached then
        local frame = self:frame()
        self.cached = frame.screen.page(frame.state, frame.data, self.t)
    end
    return self.cached
end

function Navigator:arrange(canvas, l)
    local arranged = page_layout.arrange(canvas, l, self:page(), self:frame().index, self.labels)
    self:frame().index = arranged.index
    return arranged
end

function Navigator:reload()
    local frame = self:frame()
    local data = self.gateway.load(frame.name, frame.args)
    if data == nil then return "state" end
    frame.data, self.cached = data, nil
    return "state"
end

function Navigator:set_state(state)
    self:frame().state, self.cached = state, nil
end

local function turn_page(self, delta)
    local frame = self:frame()
    frame.index = math.max(metrics.FIRST_PAGE, frame.index + delta)
    return "page"
end

function Navigator:effect(outcome)
    local handler = self.gateway.effects[outcome.effect]
    local result = handler and handler(outcome, self) or nil
    if result == nil then return self:reload() end
    return self:apply(result)
end

-- A screen that cannot open often means the one on show is out of date, so it is read again.
local function settled(self, opened)
    if opened then return "screen" end
    return self:reload()
end

function Navigator:apply(outcome)
    if outcome.back then return self:pop() end
    if outcome.exit then return "exit", outcome.result end
    if outcome.effect then return self:effect(outcome) end
    if outcome.replace then return settled(self, self:replace(outcome.replace, outcome.args)) end
    if outcome.reset then return settled(self, self:reset(outcome.reset, outcome.args)) end
    return settled(self, self:push(outcome.to, outcome.args))
end

function Navigator:press(control)
    local frame = self:frame()
    local state, outcome = frame.screen.press(frame.state, frame.data, control.id, self.t)
    self:set_state(state)
    if outcome then return self:apply(outcome) end
    return "state"
end

function Navigator:tap(control)
    if control.id == "page_prev" then return turn_page(self, -1) end
    if control.id == "page_next" then return turn_page(self, 1) end
    if control.go then return self:apply(control.go) end
    return self:press(control)
end

return navigator
