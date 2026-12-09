local demo_gateway = require("support/demo/gateway")
local demo_career = require("support/demo/career")
local demo_records = require("support/demo/records")
local gateway = require("poker/ui/gateway")
local translator = require("support/demo/translator")
local navigator = require("poker/ui/navigator")
local page_layout = require("poker/ui/page_layout")
local registry = require("poker/ui/models/registry")
local svg_canvas = require("support/svg_canvas")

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

    it("changes the buy-in in place and sits down by leaving with the choice", function()
        local nav = open("venue", { venue_id = "club" })
        local before = nav:frame().state.amount
        assert.are.equal("state", nav:tap(control_with(arrange(nav), by_id("buyin_down"))))
        assert.are.equal(before - 2000, nav:frame().state.amount)
        local kind, result = nav:tap(control_with(arrange(nav), by_id("sit")))
        assert.are.equal("exit", kind)
        assert.are.same({ sit = { effect = "sit", venue_id = "club", amount = before - 2000 } }, result)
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

    it("refuses to start on a screen the gateway cannot load", function()
        local nav, err = navigator.new({ screens = registry.screens(), gateway = demo_gateway.new(), t = t,
            start = "nowhere" })
        assert.is_nil(nav)
        assert.are.equal("unknown_screen", err.code)
    end)
end)

describe("gateway over the career, library, coach and stats modules", function()
    local calls

    local function fake_deps()
        calls = {}
        local career = demo_career.career()
        local records = { demo_records.hand_record(), demo_records.hand_record() }
        records[1].hand_number, records[2].hand_number = 25, 24
        local function record(name, value)
            return function(...)
                calls[#calls + 1] = name
                return type(value) == "function" and value(...) or value
            end
        end
        return {
            venues = { all = record("venues.all", demo_career.venues()) },
            library = {
                all = record("library.all", demo_career.characters()),
                get = record("library.get", function(id) return demo_career.character_map()[id] end),
                for_venue = record("library.for_venue", {}),
                profile_for = record("library.profile_for", demo_career.profile_for(demo_career.characters()[1])),
            },
            career = { summary = record("career.summary", demo_career.over_summary()) },
            drills = {
                generate = record("drills.generate", function(kind) return demo_records.drill(kind) end),
                check = record("drills.check", function(drill, id) return demo_records.check(drill)(id) end),
            },
            metrics = { compute = record("metrics.compute", demo_career.metrics()) },
            new_rng = record("rng", {}),
            app = {
                career = record("app.career", career), resume = record("app.resume", nil),
                days = record("app.days", 14), records = record("app.records", records),
                record = record("app.record", records[1]), hall = record("app.hall", {}),
                last_session = record("app.last_session",
                    { venue_id = "bar", bought_in = 2000, chips = 3000, hands = 9 }),
                drill_progress = record("app.drill_progress", {}), language = record("app.language", "es"),
                preferences = { get = record("preferences.get", { coach = false, pause = true }),
                    set = record("preferences.set", nil) },
                new_career = record("app.new_career", nil),
            },
        }
    end

    it("builds every screen's data from the injected modules", function()
        local api = gateway.new(fake_deps())
        local stats = api.load("stats")
        assert.are.equal(2, #stats.series)
        assert.are.same({ -750, -1500 }, stats.series)
        assert.is_truthy(table.concat(calls, ","):find("metrics.compute", 1, true))
        local history = api.load("history")
        assert.are.same({ 25, 24 }, { history.summaries[1].hand_number, history.summaries[2].hand_number })
        assert.are.same({ -750 }, { history.summaries[1].net })
        assert.are.equal(2, #history.summaries[1].hero)
        assert.are.equal(25, api.load("hand", { hand_number = 25 }).record.hand_number)
        local session = api.load("session_end")
        assert.are.equal("Bar El Farol", session.venue.name)
        assert.are.equal(2000, api.load("career_over").minimum_buy_in)
        local drill = api.load("drill", { kind = "pot_odds" })
        assert.is_true(drill.check("call").correct)
    end)

    it("turns effects into exits, resets and calls on the app", function()
        local api = gateway.new(fake_deps())
        assert.are.same({ exit = true, result = { sit = { effect = "sit", amount = 1 } } },
            api.effects.sit({ effect = "sit", amount = 1 }))
        assert.are.same({ reset = "home" }, api.effects.new_career({}))
        assert.is_nil(api.effects.set_preference({ key = "pause", value = false }))
        assert.are.same({ "app.new_career", "preferences.set" }, calls)
    end)
end)
