local boxes = require("support/boxes")
local controls = require("poker/ui/controls")
local demo = require("support/demo/frames")
local interaction = require("poker/ui/interaction")
local refresh = require("poker/ui/refresh")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local tables = require("support/tables")

local SCREENS = tables.SCREENS
local FRAMES = demo.frames()
local model_of, layout_of = tables.model_of, tables.layout_of

local function find(list, id)
    for _, control in ipairs(list) do
        if control.id == id then return control end
    end
    return nil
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
        assert.are.equal("next", model.actions[2].id)
    end)
end)

describe("controls", function()
    for _, screen in ipairs(SCREENS) do
        it("keep every button tall enough and apart at " .. screen.width .. "x" .. screen.height, function()
            local model = model_of(FRAMES[1])
            local l = layout_of(screen, #model.seats)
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
                        local next_control = list[other]
                        local message = control.id .. " " .. next_control.id
                        assert.is_false(boxes.overlaps(control.rect, next_control.rect), message)
                    end
                end
            end
        end)
    end

    it("finds the control under a tap", function()
        local model = model_of(FRAMES[1])
        local l = layout_of(SCREENS[1], #model.seats)
        local list = controls.build(l, model, interaction.new())
        local call = find(list, "call")
        assert.are.equal(call, controls.at(list, call.rect.x + 5, call.rect.y + 5))
        assert.is_nil(controls.at(list, 0, l.pot.y))
    end)
end)

describe("interaction", function()
    local model = model_of(FRAMES[1])
    local l = layout_of(SCREENS[1], #model.seats)

    it("submits calls and checks without asking", function()
        local _, outcome = press(interaction.new(), model, l, "call")
        assert.are.same({ type = "call" }, outcome.submit)
    end)

    it("asks before folding when checking is free and goes back without submitting", function()
        local free = model_of(FRAMES[3])
        local free_layout = layout_of(SCREENS[1], #free.seats)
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
        local _, outcome = press(interaction.new(), over, layout_of(SCREENS[1], #over.seats), "next")
        assert.is_true(outcome.next_hand)
    end)
end)

describe("refresh policy", function()
    local box = { x = 0, y = 10, w = 50, h = 20 }

    it("sends the changed zones and a full refresh after the limit", function()
        local policy = refresh.new({ limit = 2 })
        local near = { { x = 0, y = 10, w = 50, h = 20 }, { x = 0, y = 30, w = 50, h = 20 } }
        local mode, regions = policy:plan("batch", near)
        assert.are.same({ "ui", { { x = 0, y = 10, w = 50, h = 40 } } }, { mode, regions })
        policy:plan("batch", { box })
        assert.are.equal("full", (policy:plan("batch", { box })))
        assert.are.equal("ui", (policy:plan("batch", { box })))
    end)

    it("keeps far apart zones as separate regions", function()
        local top = { x = 0, y = 0, w = 400, h = 200 }
        local bottom = { x = 0, y = 600, w = 400, h = 200 }
        assert.are.same({ top, bottom }, refresh.regions({ top, bottom }))
    end)

    it("merges zones when one box costs less than two updates", function()
        local a, b = { x = 0, y = 0, w = 10, h = 10 }, { x = 10, y = 0, w = 10, h = 10 }
        assert.are.same({ { x = 0, y = 0, w = 20, h = 10 } }, refresh.regions({ a, b }))
    end)

    it("never sends more than two regions and merges the closest first", function()
        local top = { x = 0, y = 0, w = 400, h = 100 }
        local near = { x = 0, y = 110, w = 400, h = 100 }
        local bottom = { x = 0, y = 700, w = 400, h = 100 }
        assert.are.same({ { x = 0, y = 0, w = 400, h = 210 }, bottom }, refresh.regions({ top, near, bottom }))
        local scattered = {}
        for index = 0, 5 do scattered[#scattered + 1] = { x = index * 100, y = index * 130, w = 50, h = 50 } end
        assert.is_true(#refresh.regions(scattered) <= 2)
    end)

    it("flashes on a full request and not at the end of a hand", function()
        local policy = refresh.new()
        assert.are.equal("full", (policy:plan("full", {})))
        assert.are.equal("ui", (policy:plan("hand_end", { box })))
        assert.is_nil((policy:plan("batch", {})))
    end)

    it("flashes the start of every tenth hand", function()
        local policy = refresh.new({ limit = math.huge })
        local flashes = 0
        for _ = 1, 30 do
            if policy:plan("hand_start", { box }) == "full" then flashes = flashes + 1 end
        end
        assert.are.equal(3, flashes)
    end)

    it("counts the hands again after a flash", function()
        local policy = refresh.new()
        for _ = 1, 9 do policy:plan("hand_start", { box }) end
        policy:plan("full", {})
        assert.are.equal("ui", (policy:plan("hand_start", { box })))
    end)

    it("names the zones that changed between two frames", function()
        local before, after = model_of(FRAMES[1]), model_of(FRAMES[2])
        local zones = refresh.diff(refresh.zone_signatures(before), refresh.zone_signatures(after))
        assert.are.same({ "bottom", "hero", "pot", "seat:2", "seat:5" }, zones)
    end)
end)

describe("drawing", function()
    for _, screen in ipairs(SCREENS) do
        it("fits every text of every demo frame at " .. screen.width .. "x" .. screen.height, function()
            for _, frame in ipairs(FRAMES) do
                local model = model_of(frame)
                local l = layout_of(screen, #model.seats)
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
