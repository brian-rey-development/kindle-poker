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
