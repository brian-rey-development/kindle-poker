local controls = require("poker/ui/controls")
local demo = require("support/demo/frames")
local interaction = require("poker/ui/interaction")
local layout = require("poker/ui/layout")
local presenter = require("poker/ui/presenter")
local svg_canvas = require("support/svg_canvas")
local table_view = require("poker/ui/draw/table")
local translator = require("support/demo/translator")

local SETTINGS = { t = translator.new("es"), coach = true }
local SCREENS = {
    { width = 600, height = 800, dpi = 167 },
    { width = 1072, height = 1448, dpi = 300 },
}
local FRAMES = demo.frames()
local SLOT_COUNT = 3

local function model_of(frame, settings)
    return presenter.table_model(frame.session, frame.state, settings or SETTINGS, frame.turn)
end

local function layout_of(screen, opponents)
    return layout.compute({ width = screen.width, height = screen.height, dpi = screen.dpi, opponents = opponents })
end

local function inside(box, outer)
    return box.x >= outer.x and box.y >= outer.y and box.x + box.w <= outer.x + outer.w
        and box.y + box.h <= outer.y + outer.h
end

local function action_rects(screen, frame)
    local model = model_of(frame)
    local l = layout_of(screen, #model.seats)
    local rects = {}
    for _, control in ipairs(controls.build(l, model, interaction.new())) do
        if control.id ~= "menu" and control.id ~= "help" then rects[#rects + 1] = control.rect end
    end
    return rects, controls.build(l, model, interaction.new()), l
end

describe("the table action row", function()
    for _, screen in ipairs(SCREENS) do
        it("keeps three slots with the same sizes and places on every street at " .. screen.width, function()
            local first = action_rects(screen, FRAMES[1])
            assert.are.equal(SLOT_COUNT, #first)
            for _, frame in ipairs(FRAMES) do
                assert.are.same(first, (action_rects(screen, frame)))
            end
        end)

        it("keeps the board and the pot where they were on every street at " .. screen.width, function()
            local reference
            for _, frame in ipairs(FRAMES) do
                local l = layout_of(screen, #model_of(frame).seats)
                local placed = { board = l.board, pot = l.pot, bar = l.bar }
                reference = reference or placed
                assert.are.same(reference, placed)
            end
        end)
    end

    it("renders the slots that cannot be used as dim and gives taps on them no control", function()
        local _, list, l = action_rects(SCREENS[1], FRAMES[2])
        assert.are.equal(SLOT_COUNT + 2, #list)
        for index = 1, SLOT_COUNT do
            assert.is_true(list[index].disabled)
            assert.are.equal("idle", list[index].id)
            local rect = list[index].rect
            assert.is_nil(controls.at(list, rect.x + 5, rect.y + 5))
        end
        assert.is_true(l.bar.h >= l.touch_min)
    end)

    it("keeps the menu and help targets at 9 mm and apart", function()
        for _, screen in ipairs(SCREENS) do
            local l = layout_of(screen, 5)
            assert.is_true(l.menu.h >= l.touch_min and l.menu.w >= l.touch_min)
            assert.is_true(l.help.h >= l.touch_min and l.help.w >= l.touch_min)
            assert.is_true(l.help.x + l.help.w <= l.menu.x)
        end
    end)

    it("enables the same slot for the same kind of action", function()
        local _, facing = action_rects(SCREENS[1], FRAMES[1])
        local _, checking = action_rects(SCREENS[1], FRAMES[3])
        assert.are.same({ "fold", "call", "raise" }, { facing[1].id, facing[2].id, facing[3].id })
        assert.are.same({ "fold", "check", "bet" }, { checking[1].id, checking[2].id, checking[3].id })
        assert.are.same({ "Pagar", "USD 0,40" }, { facing[2].label, facing[2].detail })
    end)
end)

describe("the table seats", function()
    for _, screen in ipairs(SCREENS) do
        for opponents = 1, 5 do
            it("keep the plate and the bet chip inside the seat zone with " .. opponents .. " rivals at "
                .. screen.width, function()
                local l = layout_of(screen, opponents)
                assert.are.equal(opponents, #l.seat_parts)
                for index, parts in ipairs(l.seat_parts) do
                    assert.are.same(l.seats[index], parts.slot)
                    assert.is_true(inside(parts.box, parts.slot))
                    assert.is_true(inside(parts.bet, parts.slot))
                    assert.is_true(parts.box.h >= l.px(60))
                end
            end)
        end

        it("keep the hero plate and bet chip inside the hero zone at " .. screen.width, function()
            local l = layout_of(screen, 3)
            assert.is_true(inside(l.hero.info, l.hero.rect))
            assert.is_true(inside(l.hero.bet, l.hero.rect))
            assert.is_true(l.hero.bet.y > l.hero.rect.y)
        end)
    end

    it("put the bet chip on the pot side of the plate", function()
        local l = layout_of(SCREENS[1], 5)
        for index = 1, 4 do
            assert.is_true(l.seat_parts[index].bet.y > l.seat_parts[index].box.y)
        end
        local last = l.seat_parts[5]
        assert.is_true(last.bet.y < last.box.y)
    end)
end)

local function variant(frame, mutate)
    local copy = { session = frame.session, turn = frame.turn, state = {} }
    for key, value in pairs(frame.state) do copy.state[key] = value end
    copy.state.players = {}
    for index, player in ipairs(frame.state.players) do
        copy.state.players[index] = {}
        for key, value in pairs(player) do copy.state.players[index][key] = value end
    end
    mutate(copy.state)
    return copy
end

local VARIANTS = {
    all_in_and_out = function(state)
        state.players[6].status, state.players[6].stack, state.players[6].committed = "all_in", 0, 1460
        state.players[2].status, state.players[2].stack = "out", 0
        state.players[4].stack = 1234050
    end,
    showdown = function(state)
        state.to_act = nil
        local log = {}
        for index, event in ipairs(state.log) do log[index] = event end
        log[#log + 1] = { type = "shown", seat = 2, cards = state.players[2].hole, hand_value = 1 }
        log[#log + 1] = { type = "shown", seat = 5, cards = state.players[5].hole, hand_value = 1 }
        state.log = log
    end,
    hero_folded = function(state)
        state.players[1].status, state.to_act = "folded", 3
    end,
}

describe("table drawing in every seat state", function()
    for name, mutate in pairs(VARIANTS) do
        for _, screen in ipairs(SCREENS) do
            it("fits every text of " .. name .. " at " .. screen.width, function()
                local model = model_of(variant(FRAMES[1], mutate))
                local l = layout_of(screen, #model.seats)
                local canvas = svg_canvas.new(screen.width, screen.height)
                local state = interaction.new()
                table_view.paint(canvas, l, model, state, controls.build(l, model, state))
                for _, text in ipairs(canvas.texts) do
                    assert.is_false(text.overflow, text.text)
                    assert.is_true(text.x >= 0 and text.x + text.width <= screen.width, text.text)
                end
            end)
        end
    end

    it("keeps one suit on every card, mini cards included", function()
        local model = model_of(variant(FRAMES[1], VARIANTS.showdown))
        local l = layout_of(SCREENS[1], #model.seats)
        local canvas = svg_canvas.new(SCREENS[1].width, SCREENS[1].height)
        local state = interaction.new()
        table_view.paint(canvas, l, model, state, controls.build(l, model, state))
        assert.are.equal(#model.board + #model.hero.cards + 4, #canvas.suits)
    end)

    it("draws bigger suits than the 44 px of the old board cards", function()
        local l = layout_of(SCREENS[1], 5)
        assert.is_true(l.cards.board.suit >= 50 and l.cards.hero.suit >= 60)
    end)

    it("shows no coach line when the coach preference is off", function()
        local model = model_of(FRAMES[1], { t = SETTINGS.t, coach = false })
        assert.is_nil(model.hero.coach)
        local l = layout_of(SCREENS[1], #model.seats)
        local canvas = svg_canvas.new(SCREENS[1].width, SCREENS[1].height)
        local state = interaction.new()
        table_view.paint(canvas, l, model, state, controls.build(l, model, state))
        for _, text in ipairs(canvas.texts) do
            assert.is_nil(text.text:find("Equity", 1, true))
        end
    end)
end)

local bubble = require("poker/ui/draw/bubble")

local function bubble_for(request, screen)
    local model = model_of(FRAMES[1])
    local l = layout_of(screen or SCREENS[1], #model.seats)
    local canvas = svg_canvas.new(l.width, l.height)
    return bubble.build(canvas, l, model, request), l, model, canvas
end

describe("the position bubbles", function()
    for _, screen in ipairs(SCREENS) do
        it("give every badge a 9 mm tap target that is not drawn at " .. screen.width, function()
            local l = layout_of(screen, 5)
            for _, parts in ipairs(l.seat_parts) do
                assert.is_true(parts.badge.w >= l.touch_min and parts.badge.h >= l.touch_min)
            end
            assert.is_true(l.hero.badge.w >= l.touch_min and l.hero.badge.h >= l.touch_min)
        end)

        it("stay on screen for every seat, the hero and the list at " .. screen.width, function()
            local model = model_of(FRAMES[1])
            local requests = { { kind = "all" }, { kind = "hero" } }
            for index = 1, #model.seats do requests[#requests + 1] = { kind = "seat", index = index } end
            for _, request in ipairs(requests) do
                local built, l = bubble_for(request, screen)
                assert.is_true(inside(built.bounds, { x = 0, y = 0, w = l.width, h = l.height }))
            end
        end)
    end

    it("finds the seat whose badge was tapped and explains its position", function()
        local built, l, model, canvas = bubble_for({ kind = "seat", index = 2 })
        local badge = l.seat_parts[2].badge
        local request = bubble.hit(l, model, badge.x + 5, badge.y + 5)
        assert.are.same({ kind = "seat", index = 2 }, request)
        assert.are.equal("BTN · Botón", built.items[1].title)
        assert.are.equal("Reparte. Desde el flop habla último, la mejor posición.", built.items[1].lines[1]
            .. " " .. (built.items[1].lines[2] or ""):gsub("%s+$", ""))
        assert.is_nil(bubble.hit(l, model, l.pot.x + 3, l.pot.y + 3))
        bubble.draw(canvas, l, built)
        assert.is_true(#canvas.texts >= 2)
    end)

    it("explains the six positions in table order from the question mark", function()
        local built = bubble_for({ kind = "all" })
        local titles = {}
        for index, item in ipairs(built.items) do titles[index] = item.title end
        assert.are.same({ "BTN · Botón", "SB · Ciega chica", "BB · Ciega grande", "UTG · Bajo el arma",
            "HJ · Hijack", "CO · Cutoff" }, titles)
    end)

    it("never mentions how the rivals play", function()
        local model = model_of(FRAMES[1])
        for _, entry in ipairs(model.labels.positions) do
            local text = (entry.title .. " " .. entry.text):lower()
            for _, word in ipairs({ "bots", "rival", "estilo", "dificultad", "apodo" }) do
                assert.is_nil(text:find(word, 1, true), word)
            end
        end
    end)
end)
