local demo_gateway = require("support/demo/gateway")
local translator = require("support/demo/translator")
local navigator = require("poker/ui/navigator")
local page_layout = require("poker/ui/page_layout")
local registry = require("poker/ui/models/registry")
local svg_canvas = require("support/svg_canvas")
local venues = require("poker/career/venues")

local t = translator.new("es")
local SCREEN = { width = 600, height = 800, dpi = 167 }

local function open(start, args)
    return assert(navigator.new({ screens = registry.screens(), gateway = demo_gateway.new(), t = t, start = start,
        args = args }))
end

local function arrange(nav)
    local l = page_layout.compute(SCREEN)
    return nav:arrange(svg_canvas.new(SCREEN.width, SCREEN.height), l)
end

local function control_with(arranged, predicate)
    for _, control in ipairs(page_layout.tappable(arranged)) do
        if predicate(control) then return control end
    end
    return nil
end

local function by_id(id)
    return function(control) return control.id == id end
end

describe("navigator", function()
    it("opens a screen from the home dock, goes back and exits from the root", function()
        local nav = open("home")
        local dock = control_with(arrange(nav), function(control) return control.go and control.go.to == "library" end)
        assert.are.equal("screen", nav:tap(dock))
        assert.are.equal("library", nav:frame().name)
        local back = control_with(arrange(nav), by_id("back"))
        assert.are.equal("screen", nav:tap(back))
        assert.are.equal("home", nav:frame().name)
        assert.are.equal("exit", nav:pop())
    end)

    it("turns pages without losing the screen and clamps at the ends", function()
        local nav = open("library")
        assert.are.equal("page", nav:tap({ id = "page_next" }))
        assert.are.equal(2, arrange(nav).index)
        for _ = 1, 40 do nav:tap({ id = "page_next" }) end
        local last = arrange(nav)
        assert.are.equal(last.pages, last.index)
        nav:tap({ id = "page_prev" })
        assert.are.equal(last.pages - 1, arrange(nav).index)
    end)

    it("measures a page once while only the page index changes, and again when the state changes", function()
        local nav = open("library")
        local l, canvas, measures = page_layout.compute(SCREEN), svg_canvas.new(SCREEN.width, SCREEN.height), 0
        local measure = canvas.measure
        canvas.measure = function(...) measures = measures + 1 return measure(...) end
        nav:arrange(canvas, l)
        local first = measures
        assert.is_true(first > 0)
        nav:tap({ id = "page_next" })
        nav:arrange(canvas, l)
        local second = measures
        assert.is_true(second - first < first)
        nav:arrange(canvas, l)
        assert.are.equal(second, measures)
        nav:set_state(nav:frame().state)
        nav:arrange(canvas, l)
        assert.is_true(measures - second >= first)
    end)

    it("changes the buy-in in place and sits down by leaving with the choice", function()
        local nav = open("venue", { venue_id = "central_club" })
        local before = nav:frame().state.amount
        local step = venues.get("central_club").big_blind * 10
        assert.are.equal("state", nav:tap(control_with(arrange(nav), by_id("buyin_down"))))
        assert.are.equal(before - step, nav:frame().state.amount)
        local kind, result = nav:tap(control_with(arrange(nav), by_id("sit")))
        assert.are.equal("exit", kind)
        assert.are.same({ sit = { effect = "sit", venue_id = "central_club", amount = before - step } }, result)
    end)

    it("flips a setting through the gateway and reloads the screen with the new value", function()
        local nav = open("settings")
        assert.are.equal("state", nav:tap(control_with(arrange(nav), by_id("toggle:coach"))))
        assert.is_false(nav:frame().data.preferences.coach)
        assert.are.equal("No", nav:page().blocks[2].trail)
    end)

    it("moves to the next drill keeping the tally", function()
        local nav = open("drill", { kind = "pot_odds" })
        nav:tap(control_with(arrange(nav), by_id("opt:call")))
        assert.are.equal("screen", nav:tap(control_with(arrange(nav), by_id("next"))))
        assert.are.equal(1, nav:frame().state.done)
        assert.are.equal(1, nav:frame().state.correct)
        assert.are.equal("question", nav:frame().state.phase)
    end)

    it("replaces the top screen, resets the stack and stays put when the target cannot open", function()
        local nav = open("home")
        assert.are.equal("screen", nav:apply({ to = "library" }))
        assert.are.equal("screen", nav:apply({ replace = "training" }))
        assert.are.equal("training", nav:frame().name)
        assert.are.equal(2, #nav.stack)
        assert.are.equal("state", nav:apply({ to = "nowhere" }))
        assert.are.equal("state", nav:apply({ replace = "nowhere" }))
        assert.are.equal("training", nav:frame().name)
        assert.are.equal("screen", nav:apply({ reset = "home" }))
        assert.are.equal(1, #nav.stack)
        assert.are.equal("exit", nav:pop())
    end)

    it("refuses to start on a screen the gateway cannot load", function()
        local nav, err = navigator.new({ screens = registry.screens(), gateway = demo_gateway.new(), t = t,
            start = "nowhere" })
        assert.is_nil(nav)
        assert.are.equal("unknown_screen", err.code)
    end)
end)
