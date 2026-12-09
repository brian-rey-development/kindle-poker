local controls = require("poker/ui/controls")
local demo = require("support/demo/frames")
local translator = require("support/demo/translator")
local interaction = require("poker/ui/interaction")
local layout = require("poker/ui/layout")
local live_source = require("poker/ui/live_source")
local presenter = require("poker/ui/presenter")
local refresh = require("poker/ui/refresh")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")

local SETTINGS = { t = translator.new("es"), coach = true }
local SCREENS = {
    { width = 600, height = 800, dpi = 167 },
    { width = 1072, height = 1448, dpi = 300 },
}
local FRAMES = demo.frames()

local function model_of(frame)
    return presenter.table_model(frame.session, frame.state, SETTINGS, frame.turn)
end

local function layout_of(screen, model)
    return layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi, opponents = #model.seats })
end

local function find(list, id)
    for _, control in ipairs(list) do
        if control.id == id then return control end
    end
    return nil
end

local function overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function press(state, model, l, id, hold)
    local control = find(controls.build(l, model, state), id)
    return interaction.press(state, model, control, hold)
end

describe("demo frames", function()
    it("build a model for every step and never reveal a bot's cards", function()
        for _, frame in ipairs(FRAMES) do
            for _, seat in ipairs(model_of(frame).seats) do
                assert.is_nil(seat.cards)
            end
        end
    end)

    it("end on a won hand with the next hand button", function()
        local model = model_of(FRAMES[4])
        assert.are.equal("Ganaste USD 3,20", model.status.text)
        assert.are.equal("next", model.actions[1].id)
    end)
end)

describe("controls", function()
    for _, screen in ipairs(SCREENS) do
        it("keep every button tall enough and apart at " .. screen.width .. "x" .. screen.height, function()
            local model = model_of(FRAMES[1])
            local l = layout_of(screen, model)
            local sizing = { mode = "sizing", total = model.sizing.default }
            local confirm = { mode = "confirm", confirm = model.actions[1].confirm or { accept = "x", prompt = "y" } }
            for _, state in ipairs({ interaction.new(), sizing, confirm }) do
                local list = controls.build(l, model, state)
                for index, control in ipairs(list) do
                    if control.id ~= "menu" then
                        assert.is_true(control.rect.h >= l.touch_min, control.id)
                        assert.is_true(control.rect.x + control.rect.w <= l.width)
                    end
                    for other = index + 1, #list do
                        assert.is_false(overlaps(control.rect, list[other].rect), control.id .. " " .. list[other].id)
                    end
                end
            end
        end)
    end

    it("finds the control under a tap", function()
        local model = model_of(FRAMES[1])
        local l = layout_of(SCREENS[1], model)
        local list = controls.build(l, model, interaction.new())
        local call = find(list, "call")
        assert.are.equal(call, controls.at(list, call.rect.x + 5, call.rect.y + 5))
        assert.is_nil(controls.at(list, 0, l.pot.y))
    end)
end)

describe("interaction", function()
    local model = model_of(FRAMES[1])
    local l = layout_of(SCREENS[1], model)

    it("submits calls and checks without asking", function()
        local _, outcome = press(interaction.new(), model, l, "call")
        assert.are.same({ type = "call" }, outcome.submit)
    end)

    it("asks before folding when checking is free and goes back without submitting", function()
        local free = model_of(FRAMES[3])
        local free_layout = layout_of(SCREENS[1], free)
        local state, outcome = press(interaction.new(), free, free_layout, "fold")
        assert.is_nil(outcome)
        assert.are.equal("confirm", state.mode)
        local back = press(state, free, free_layout, "back")
        assert.are.equal("actions", back.mode)
        local _, accepted = press(state, free, free_layout, "accept")
        assert.are.same({ type = "fold" }, accepted.submit)
    end)

    it("opens the sizing bar at the default size and steps by a big blind, ten on hold", function()
        local state = press(interaction.new(), model, l, "raise")
        assert.are.equal("sizing", state.mode)
        assert.are.equal(model.sizing.default, state.total)
        local up = press(state, model, l, "step_up")
        assert.are.equal(state.total + model.sizing.step, up.total)
        local held = press(state, model, l, "step_up", true)
        assert.are.equal(state.total + 10 * model.sizing.step, held.total)
        local down = press(press(interaction.new(), model, l, "raise"), model, l, "step_down", true)
        assert.are.equal(math.max(model.sizing.min, model.sizing.default - 10 * model.sizing.step), down.total)
    end)

    it("submits the chosen raise as a street total", function()
        local state = { mode = "sizing", total = 200 }
        local _, outcome = press(state, model, l, "sizing_confirm")
        assert.are.same({ type = "raise", amount = 200 }, outcome.submit)
    end)

    it("asks before going all-in from the sizing bar", function()
        local quick = find(controls.build(l, model, { mode = "sizing", total = model.sizing.default }), "size")
        local state = press({ mode = "sizing", total = model.sizing.default }, model, l, "size")
        assert.are.equal(quick.total, state.total)
        local all_in = { mode = "sizing", total = model.sizing.max }
        local confirming, outcome = press(all_in, model, l, "sizing_confirm")
        assert.is_nil(outcome)
        assert.are.equal("sizing", confirming.return_mode)
        local _, accepted = press(confirming, model, l, "accept")
        assert.are.same({ type = "all_in" }, accepted.submit)
        assert.are.equal("sizing", press(confirming, model, l, "back").mode)
    end)

    it("reports the menu and the next hand", function()
        assert.is_true(select(2, press(interaction.new(), model, l, "menu")).menu)
        local over = model_of(FRAMES[4])
        local _, outcome = press(interaction.new(), over, layout_of(SCREENS[1], over), "next")
        assert.is_true(outcome.next_hand)
    end)
end)

describe("refresh policy", function()
    local box = { x = 0, y = 10, w = 50, h = 20 }

    it("sends one region per batch and a full refresh after the limit", function()
        local policy = refresh.new({ limit = 2 })
        local mode, region = policy:plan("batch", { box, { x = 100, y = 0, w = 10, h = 10 } })
        assert.are.same({ "ui", { x = 0, y = 0, w = 110, h = 30 } }, { mode, region })
        policy:plan("batch", { box })
        assert.are.equal("full", (policy:plan("batch", { box })))
        assert.are.equal("ui", (policy:plan("batch", { box })))
    end)

    it("flashes at the end of a hand and skips empty batches", function()
        local policy = refresh.new()
        assert.are.equal("full", (policy:plan("hand_end", {})))
        assert.is_nil((policy:plan("batch", {})))
    end)

    it("names the zones that changed between two frames", function()
        local zones = refresh.changed_zones(model_of(FRAMES[1]), model_of(FRAMES[2]))
        assert.are.same({ "bottom", "hero", "pot", "seat:2", "seat:3", "seat:4", "seat:5" }, zones)
    end)
end)

describe("drawing", function()
    for _, screen in ipairs(SCREENS) do
        it("fits every text of every demo frame at " .. screen.width .. "x" .. screen.height, function()
            for _, frame in ipairs(FRAMES) do
                local model = model_of(frame)
                local l = layout_of(screen, model)
                local canvas = svg_canvas.new(screen.width, screen.height)
                local state = interaction.new()
                table_view.paint(canvas, l, model, state, controls.build(l, model, state))
                for _, text in ipairs(canvas.texts) do
                    assert.is_false(text.overflow, text.text)
                    assert.is_true(text.x >= 0 and text.x + text.width <= screen.width, text.text)
                end
            end
        end)
    end
end)

describe("live source", function()
    local function fake()
        local calls = {}
        local state = { to_act = 1, players = {}, log = {} }
        local function record(name, ...)
            calls[#calls + 1] = name
            return ...
        end
        local api = {
            current_hand = function() return state end,
            finish_hand = function(session) return record("finish", session) end,
            start_hand = function(session) return record("start", session, state, { { type = "hand_started" } }) end,
        }
        local driver = {
            human_act = function(session, action) return record(action.type, session, { { type = "acted" } }) end,
            advance = function(session, deps) return record("advance:" .. deps.budget_ms, session, {}) end,
        }
        local source = live_source.new({
            session = { id = 1 }, api = api, driver = driver, clock = {}, budget_ms = 60,
            legal = function() return { fold = true } end,
            describe = function() return { roster = {} } end,
        })
        return source, calls
    end

    it("calls the driver for the human and for the bots, with the legal actions when it is the hero's turn", function()
        local source, calls = fake()
        local frame = source:human_act({ type = "call" })
        assert.are.same({ fold = true }, frame.turn.legal)
        assert.are.same({ { type = "acted" } }, frame.turn.pending_events)
        source:advance()
        source:next_hand()
        assert.are.same({ "call", "advance:60", "finish", "start" }, calls)
    end)
end)
