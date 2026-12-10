local demo = require("support/demo/frames")
local koreader_stub = require("support/koreader_stub")
local translator = require("support/demo/translator")

local FACING_BET, HAND_OVER = demo.frames()[1], demo.frames()[4]

describe("leaving a table whose save fails", function()
    local app, shown, left

    before_each(function()
        local manager = koreader_stub.install().modules["ui/uimanager"]
        manager.setDirty = function() end
        manager.tickAfterNext = function() end
        manager.scheduleIn = function() end
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
        local frame, opened = FACING_BET, 0
        local source = {
            open = function() opened = opened + 1; return frame end,
            is_over = function() return false end, flush = function() return true end,
            leave = function() frame = HAND_OVER; return nil, { code = "write_failed" } end,
        }
        left = false
        app = require("poker/ui/table_app").start({
            source = source, t = translator.new("es"), on_leave = function() left = true end,
            game = { preferences = function() return { pause = true } end },
        })
        shown = function() return app.frame end
        assert.are.equal(1, opened)
    end)

    it("stays at the table and shows the frame the run has now, so no button is dead", function()
        app:leave()
        assert.is_false(left)
        assert.are.equal(HAND_OVER, shown())
    end)
end)

describe("the hands of this table", function()
    local app, closed, scheduled, shut

    local function item(label)
        for _, entry in ipairs(app:menu_items()) do
            if entry.text == label then return entry end
        end
    end

    before_each(function()
        local manager = koreader_stub.install().modules["ui/uimanager"]
        scheduled, shut, closed = {}, {}, nil
        manager.setDirty = function() end
        manager.tickAfterNext = function() end
        manager.scheduleIn = function(_, _, task) scheduled[#scheduled + 1] = task end
        local close = manager.close
        manager.close = function(self, widget)
            shut[widget] = true
            return close(self, widget)
        end
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
        app = require("poker/ui/table_app").start({
            source = { open = function() return FACING_BET end, is_over = function() return false end,
                flush = function() return true end },
            t = translator.new("es"), on_leave = function() end,
            open_hands = function(on_close) closed = on_close; return true end,
            game = { preferences = function() return { pause = true } end },
        })
    end)

    it("holds the rivals while the hands are open and lets them move once they close", function()
        local rival = function() end
        app.timer = rival
        app:open_menu()
        item("Manos en esta mesa").callback()
        assert.is_nil(app.menu)
        assert.is_true(app.timer_waiting)
        assert.are.same({}, scheduled)
        app:resume_timer()
        assert.are.same({}, scheduled)
        closed()
        assert.is_false(app.timer_waiting)
        assert.are.same({ rival }, scheduled)
        assert.is_nil(shut[app.screen])
        assert.are.equal(FACING_BET, app.frame)
    end)
end)
