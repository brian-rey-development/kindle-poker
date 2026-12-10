-- Just enough of KOReader to run the plugin's own screens headlessly: windows, a task queue, rotation and menus.
local koreader_stub = {}

local LANDSCAPE = 1
local UPRIGHT = 0
local SCREEN = { width = 600, height = 800, dpi = 167 }
local MAX_TASKS = 500
local AVERAGE_GLYPH = 8
local BASELINE = 14

local function class(base)
    local cls = {}
    cls.__index = cls
    if base then setmetatable(cls, { __index = base }) end
    cls.extend = function(self, fields)
        local child = fields or {}
        child.__index = child
        return setmetatable(child, { __index = self })
    end
    cls.new = function(self, fields)
        local object = setmetatable(fields or {}, self)
        object.key_events = object.key_events or {}
        if object.init then object:init() end
        return object
    end
    return cls
end

local function build_ui(state)
    local manager = { windows = state.windows }
    function manager:show(widget)
        if widget.is_info then
            state.messages[#state.messages + 1] = widget.text
            return
        end
        self.windows[#self.windows + 1] = widget
        if widget.onShow then widget:onShow() end
    end
    function manager:close(widget)
        for index, window in ipairs(self.windows) do
            if window == widget then
                table.remove(self.windows, index)
                if widget.onCloseWidget then widget:onCloseWidget() end
                return
            end
        end
    end
    function manager.broadcastEvent(_, event)
        state.events[#state.events + 1] = event
        return false
    end
    function manager.scheduleIn(_, _, task) state.tasks[#state.tasks + 1] = task end
    function manager.nextTick(_, task) manager.scheduleIn(manager, 0, task) end
    function manager.tickAfterNext(_, task) manager.scheduleIn(manager, 0, task) end
    function manager.unschedule(_, task)
        for index = #state.tasks, 1, -1 do
            if state.tasks[index] == task then table.remove(state.tasks, index) end
        end
    end
    function manager.setDirty(_, widget, mode)
        state.repaints = state.repaints + 1
        if widget == nil and mode == "full" then state.full_refreshes = state.full_refreshes + 1 end
    end
    return manager
end

local function build_device(state)
    local screen = { rotation = LANDSCAPE, DEVICE_ROTATED_UPRIGHT = UPRIGHT }
    function screen.getWidth() return SCREEN.width end
    function screen.getHeight() return SCREEN.height end
    function screen.getDPI() return SCREEN.dpi end
    function screen.scaleBySize(_, size) return size end
    function screen.getRotationMode(self) return self.rotation end
    function screen.setRotationMode(self, mode)
        self.rotation = mode
        state.rotations[#state.rotations + 1] = mode
    end
    return {
        screen = screen, input = { group = { Back = {} } },
        hasKeys = function() return true end,
    }
end

local function widget_stubs(state)
    local text_widget = class()
    function text_widget.free() end
    function text_widget:getWidth() return math.min(#self.text * AVERAGE_GLYPH, self.max_width or math.huge) end
    function text_widget.getBaseline() return BASELINE end
    function text_widget.paintTo() end
    local menu = class()
    function menu:switchItemTable(_, items) self.item_table = items end
    return {
        ["ui/widget/container/inputcontainer"] = class(),
        ["ui/widget/container/widgetcontainer"] = class(),
        ["ui/widget/infomessage"] = (function()
            local info = class()
            info.is_info = true
            return info
        end)(),
        ["ui/widget/menu"] = menu,
        ["ui/widget/textwidget"] = text_widget,
        ["ui/event"] = { new = function(_, name, ...) return { name = name, args = { ... } } end },
        ["ui/geometry"] = { new = function(_, box) return box end },
        ["ui/gesturerange"] = { new = function(_, box) return box end },
        ["ui/font"] = { getFace = function() return {} end },
        ["ui/renderimage"] = {
            renderSVGImageFile = function() return nil end, renderImageFile = function() return nil end,
        },
        ["ffi/blitbuffer"] = { Color8 = function(ink) return ink end },
        ["logger"] = { warn = function(...) state.warnings[#state.warnings + 1] = { ... } end, info = function() end },
    }
end

local function install_modules(state)
    local modules = widget_stubs(state)
    modules["ui/uimanager"] = build_ui(state)
    modules["device"] = build_device(state)
    for name, module in pairs(modules) do
        package.preload[name], package.loaded[name] = function() return module end, nil
    end
    return modules
end

local function drive(state)
    local control = {}
    function control.top() return state.windows[#state.windows] end
    function control.run_tasks()
        local ran = 0
        while #state.tasks > 0 and ran < MAX_TASKS do
            local task = table.remove(state.tasks, 1)
            task()
            ran = ran + 1
        end
        return ran
    end
    function control.tap(window, control_id_or_test)
        for _, candidate in ipairs(window.controls or window.tappable) do
            local matches = type(control_id_or_test) == "function" and control_id_or_test(candidate)
                or candidate.id == control_id_or_test
            if matches then
                local rect = candidate.rect
                window:onTap(nil, { pos = { x = rect.x + rect.w / 2, y = rect.y + rect.h / 2 } })
                return true
            end
        end
        return false
    end
    function control.select(menu, text)
        for _, item in ipairs(menu.item_table) do
            if item.text == text then return menu.onMenuSelect(menu, item) end
        end
    end
    return control
end

-- Registers the stand-ins and returns the state to look at and the controls to drive it with.
function koreader_stub.install()
    local state = {
        windows = {}, tasks = {}, messages = {}, warnings = {}, rotations = {}, events = {}, repaints = 0,
        full_refreshes = 0,
    }
    state.modules = install_modules(state)
    state.screen = state.modules["device"].screen
    state.driver = drive(state)
    return state
end

return koreader_stub
