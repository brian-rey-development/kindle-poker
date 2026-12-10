local demo = require("support/demo/frames")
local gen = require("support/gen")
local koreader_stub = require("support/koreader_stub")
local translator = require("support/demo/translator")

local FRAMES = demo.frames()
local FACING_BET, HAND_OVER = FRAMES[1], FRAMES[4]
local SCREEN_AREA = 600 * 800
local HANDS = 25
local HANDS_PER_FLASH = 10

local function area(box)
    return box.w * box.h
end

local function inside(rect, region)
    return rect.x >= region.x and rect.y >= region.y
        and rect.x + rect.w <= region.x + region.w and rect.y + rect.h <= region.y + region.h
end

local function inside_some(rect, regions)
    for _, region in ipairs(regions) do
        if inside(rect, region) then return true end
    end
    return false
end

local function assert_contained(rects, regions)
    for _, rect in ipairs(rects) do
        assert.is_true(inside_some(rect, regions), "a changed zone is outside every dirty region")
    end
end

describe("the table refreshes", function()
    local ko, app, requests, source

    local function record_requests()
        local manager = ko.modules["ui/uimanager"]
        manager.setDirty = function(_, _, request)
            local mode, region = request()
            requests[#requests + 1] = { mode = mode, region = region }
        end
        manager.tickAfterNext = function() end
    end

    local function modes()
        local out = {}
        for _, request in ipairs(requests) do out[#out + 1] = request.mode end
        return out
    end

    local function count(mode)
        local total = 0
        for _, request in ipairs(requests) do
            if request.mode == mode then total = total + 1 end
        end
        return total
    end

    before_each(function()
        ko = koreader_stub.install()
        requests = {}
        record_requests()
        source = {
            open = function() return FACING_BET end,
            next_hand = function() return FACING_BET end,
            is_over = function() return false end,
            save = function() end,
        }
        app = require("poker/ui/table_app").start({
            source = source, t = translator.new("es"), on_leave = function() end,
            game = { preferences = function() return { pause = true } end },
        })
    end)

    it("flashes once when the table opens", function()
        assert.are.same({ "full" }, modes())
    end)

    it("paints the end of a hand without a flash", function()
        local before = #requests
        app:present(HAND_OVER, "batch")
        assert.is_true(#requests > before)
        assert.are.equal(1, count("full"))
    end)

    it("flashes the next hand only every tenth hand", function()
        for hand = 1, HANDS do
            source.next_hand = function() return hand % 2 == 0 and FACING_BET or HAND_OVER end
            app:next_hand()
        end
        assert.are.equal(1 + math.floor(HANDS / HANDS_PER_FLASH), count("full"))
    end)

    it("sends one region per zone when the zones are far apart", function()
        requests = {}
        app.screen:request_refresh("batch", { "header", "bottom" })
        assert.are.equal(2, #requests)
    end)

    it("sends one region when the zones sit next to each other", function()
        requests = {}
        local zone = app.screen:zone_rect("bottom")
        app.screen:request_refresh("batch", { zone, { x = zone.x, y = zone.y, w = zone.w, h = zone.h } })
        assert.are.equal(1, #requests)
    end)

    it("covers a rival action with two regions and under two thirds of the screen", function()
        requests = {}
        app.screen:request_refresh("batch", { "seat:1", "seat:2", "pot", "bottom" })
        local covered = 0
        for _, request in ipairs(requests) do covered = covered + area(request.region) end
        assert.are.equal(2, #requests)
        assert.is_true(covered / SCREEN_AREA < 0.65, covered / SCREEN_AREA)
        local regions = {}
        for _, request in ipairs(requests) do regions[#regions + 1] = request.region end
        assert_contained(app.screen:zone_rects({ "seat:1", "seat:2", "pot", "bottom" }), regions)
    end)

    it("repaints every changed zone and never more than two regions, whatever zones changed", function()
        local zones = { "header", "board", "pot", "hero", "bottom" }
        for seat = 1, #app.screen.model.seats do zones[#zones + 1] = "seat:" .. seat end
        gen.property("changed table zones", { cases = 200 }, function(r, ctx)
            local changed = {}
            for _, zone in ipairs(zones) do
                if gen.int(r, 0, 1) == 1 then changed[#changed + 1] = zone end
            end
            ctx.case = table.concat(changed, ",")
            local rects = app.screen:zone_rects(changed)
            local regions = require("poker/ui/refresh").regions(rects)
            assert.is_true(#regions <= 2, #regions .. " regions")
            assert_contained(rects, regions)
        end)
    end)

    it("repaints every rectangle it is given, including empty and repeated ones", function()
        gen.property("random rectangles", { cases = 200 }, function(r, ctx)
            local rects = {}
            for index = 1, gen.int(r, 1, 9) do
                rects[index] = {
                    x = gen.int(r, 0, 560), y = gen.int(r, 0, 760), w = gen.int(r, 0, 200), h = gen.int(r, 0, 200),
                }
            end
            ctx.case = gen.inspect(rects)
            local regions = require("poker/ui/refresh").regions(rects)
            assert.is_true(#regions <= 2, #regions .. " regions")
            assert_contained(rects, regions)
        end)
    end)
end)

describe("the rivals move after the hero's move is on the screen", function()
    local log

    local function open_with(pause)
        local manager = require("ui/uimanager")
        local set_dirty = manager.setDirty
        manager.setDirty = function(...) log[#log + 1] = "paint"; return set_dirty(...) end
        manager.scheduleIn = function(_, delay) log[#log + 1] = "in:" .. delay end
        manager.tickAfterNext = function() log[#log + 1] = "tick" end
        local rivals_turn = { session = FACING_BET.session, turn = FACING_BET.turn,
            state = setmetatable({ to_act = 2 }, { __index = FACING_BET.state }) }
        local source = {
            open = function() return rivals_turn end, next_hand = function() return rivals_turn end,
            is_over = function() return false end, flush = function() return true end,
        }
        require("poker/ui/table_app").start({
            source = source, t = translator.new("es"), on_leave = function() end,
            game = { preferences = function() return { pause = pause } end },
        })
    end

    before_each(function()
        koreader_stub.install()
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
        log = {}
    end)

    it("waits for the next tick when the pause is off, so the paint comes first", function()
        open_with(false)
        local paint, tick
        for index, entry in ipairs(log) do
            paint = paint or (entry == "paint" and index or nil)
            tick = tick or (entry == "tick" and index or nil)
        end
        assert.is_truthy(paint)
        assert.is_truthy(tick)
        assert.is_true(paint < tick)
        for _, entry in ipairs(log) do assert.are_not.equal("in:0", entry) end
    end)

    it("keeps the pause as a timed wait when the pause is on", function()
        open_with(true)
        assert.is_truthy(tostring(table.concat(log, ",")):find("in:0.45", 1, true))
        for _, entry in ipairs(log) do assert.are_not.equal("tick", entry) end
    end)
end)

describe("the thinking status of a rival", function()
    local ko, requests

    local function rival_frame(seat)
        return { session = FACING_BET.session, turn = FACING_BET.turn,
            state = setmetatable({ to_act = seat }, { __index = FACING_BET.state }) }
    end

    local function dirty_regions_in_a_batch(pause)
        local frames = { rival_frame(2), rival_frame(3), FACING_BET }
        local shown = 1
        requests = {}
        local source = {
            open = function() return frames[1] end, is_over = function() return false end,
            advance = function() shown = shown + 1 return frames[shown] end, flush = function() return true end,
        }
        local app = require("poker/ui/table_app").start({
            source = source, t = translator.new("es"), on_leave = function() end,
            game = { preferences = function() return { pause = pause } end },
        })
        requests = {}
        app:advance()
        app:advance()
        return #requests
    end

    before_each(function()
        ko = koreader_stub.install()
        ko.modules["ui/uimanager"].setDirty = function(_, _, request)
            local _, region = request()
            requests[#requests + 1] = region
        end
        ko.modules["ui/uimanager"].tickAfterNext = function() end
        ko.modules["ui/uimanager"].scheduleIn = function() end
        for name in pairs(package.loaded) do
            if name:find("^poker/ui/") then package.loaded[name] = nil end
        end
    end)

    it("is painted with the pause on and left out with the pause off, which saves refreshes", function()
        local with_pause = dirty_regions_in_a_batch(true)
        local without_pause = dirty_regions_in_a_batch(false)
        assert.is_true(without_pause < with_pause, without_pause .. " against " .. with_pause)
    end)
end)
