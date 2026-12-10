local demo = require("support/demo/frames")
local koreader_stub = require("support/koreader_stub")
local translator = require("support/demo/translator")

local FACING_BET = demo.frames()[1]
local RIVAL_SEAT = 2
local TICKS = 4

-- KOReader's UIManager: tickAfterNext waits two ticks and returns the wrapper that has to be unscheduled.
local function install_clock()
    local manager = koreader_stub.install().modules["ui/uimanager"]
    local queue = {}
    local function add(action) queue[#queue + 1] = action end
    manager.setDirty = function() end
    manager.scheduleIn = function(_, _, action) add(action) end
    manager.nextTick = function(_, action) add(action) end
    manager.tickAfterNext = function(_, action)
        local wrapper = function() manager:nextTick(action) end
        add(wrapper)
        return wrapper
    end
    manager.unschedule = function(_, action)
        for index = #queue, 1, -1 do
            if queue[index] == action then table.remove(queue, index) end
        end
    end
    return function()
        local now = queue
        queue = {}
        for _, action in ipairs(now) do action() end
    end
end

describe("the timer of the rivals", function()
    local tick, advanced, app

    before_each(function()
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
        tick, advanced = install_clock(), 0
        local rivals_turn = { session = FACING_BET.session, turn = FACING_BET.turn,
            state = setmetatable({ to_act = RIVAL_SEAT }, { __index = FACING_BET.state }) }
        local source = {
            open = function() return rivals_turn end, is_over = function() return false end,
            flush = function() return true end,
            advance = function() advanced = advanced + 1; return FACING_BET end,
        }
        app = require("poker/ui/table_app").start({
            source = source, t = translator.new("es"), on_leave = function() end,
            game = { preferences = function() return { pause = false } end },
        })
    end)

    local function run_ticks()
        for _ = 1, TICKS do tick() end
    end

    it("does not move the rivals of a table that closed before the first tick", function()
        app:closed()
        run_ticks()
        assert.are.equal(0, advanced)
    end)

    it("moves the rivals once when the Kindle slept and woke before the first tick", function()
        app:suspend_timer()
        app:resume_timer()
        run_ticks()
        assert.are.equal(1, advanced)
    end)

    it("does not move the rivals while the Kindle sleeps", function()
        app:suspend_timer()
        run_ticks()
        assert.are.equal(0, advanced)
    end)
end)
