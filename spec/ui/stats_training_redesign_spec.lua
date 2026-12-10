local demo_gateway = require("support/demo/gateway")
local stats = require("poker/ui/models/stats")
local training = require("poker/ui/models/training")
local translator = require("support/demo/translator")

local t = translator.new("es")
local gateway = demo_gateway.new()

local function load(name, args)
    return gateway.load(name, args)
end

local function blocks_of(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

local function index_of_text(page, text)
    for index, block in ipairs(page.blocks) do
        if block.kind == "text" and block.text == text then return index end
    end
    return nil
end

local function stat_named(page, label)
    for _, block in ipairs(blocks_of(page, "stat")) do
        if block.label == label then return block end
    end
    return nil
end

local function find_text(page, text)
    local index = index_of_text(page, text)
    return index and page.blocks[index] or nil
end

local function stats_data(series, hands, af)
    local data = load("stats")
    data.series = series
    data.metrics = { hands = hands, vpip = 0.26, pfr = 0.19, af = af or 2.4, wtsd = 0.27, coach_accuracy = 0.71 }
    return data
end

describe("stats as three questions", function()
    it("opens the winning section with the chart, whose last value is the net result", function()
        local page = stats.page({}, load("stats"), t)
        local start = index_of_text(page, "¿Estoy ganando?")
        assert.is_truthy(start)
        assert.are.equal("chart", page.blocks[start + 1].kind)
        assert.are.equal("+USD 447,56", page.blocks[start + 1].last_text)
        assert.are.equal("stat", page.blocks[start + 2].kind)
        assert.are.equal("USD por 100 manos", page.blocks[start + 2].label)
    end)

    it("turns the session total into USD per 100 hands", function()
        local page = stats.page({}, stats_data({ 1000, 3240 }, 4), t)
        assert.are.equal("+USD 810,00", stat_named(page, "USD por 100 manos").value)
    end)

    it("shows a dash for USD per 100 hands and empty bars when no hand was played", function()
        local page = stats.page({}, stats_data({}, 0), t)
        assert.are.equal("-", stat_named(page, "USD por 100 manos").value)
        for _, bar in ipairs(blocks_of(page, "bar")) do
            assert.are.equal("-", bar.value_text)
            assert.are.equal(0, bar.ratio)
        end
    end)

    it("draws VPIP, PFR and aggression as bars with the usual range as a note", function()
        local bars = blocks_of(stats.page({}, load("stats"), t), "bar")
        assert.are.equal(3, #bars)
        assert.are.same({ "VPIP", "26%", 0.26, "Lo habitual va de 20 a 28%" },
            { bars[1].label, bars[1].value_text, bars[1].ratio, bars[1].note })
        assert.are.same({ "PFR", "19%", 0.19, "Lo habitual va de 15 a 22%" },
            { bars[2].label, bars[2].value_text, bars[2].ratio, bars[2].note })
        assert.are.same({ "Agresión", "2,4", 0.6, "Lo habitual va de 2 a 3" },
            { bars[3].label, bars[3].value_text, bars[3].ratio, bars[3].note })
    end)

    it("caps the aggression bar at full when the factor is very high", function()
        local bars = blocks_of(stats.page({}, stats_data({ 100 }, 1, 9), t), "bar")
        assert.are.equal(1, bars[3].ratio)
    end)

    it("keeps WTSD and coach accuracy under how the player plays", function()
        local page = stats.page({}, load("stats"), t)
        local labels = {}
        for _, block in ipairs(blocks_of(page, "stat")) do labels[#labels + 1] = block.label end
        assert.are.same({ "USD por 100 manos", "WTSD", "Precisión" }, labels)
    end)

    it("leaves out where the player loses, since no venue or street data reaches the page", function()
        local page = stats.page({}, load("stats"), t)
        assert.is_nil(find_text(page, "¿Dónde pierdo?"))
        local headers = {}
        for _, block in ipairs(blocks_of(page, "text")) do headers[#headers + 1] = block.text end
        assert.are.same({ "¿Estoy ganando?", "¿Cómo juego?" }, headers)
    end)
end)

describe("training as a program", function()
    local function progress_of(entries)
        return { progress = entries }
    end

    it("points the first untried drill to next", function()
        assert.are.equal("pot_odds", training.next_kind({}))
        assert.are.equal("preflop_open", training.next_kind({ pot_odds = { done = 12, correct = 9 } }))
    end)

    it("points to the least accurate drill once every drill was tried", function()
        local all = {
            pot_odds = { done = 10, correct = 9 }, preflop_open = { done = 4, correct = 1 },
            best_hand = { done = 5, correct = 4 }, equity_guess = { done = 2, correct = 1 },
        }
        assert.are.equal("preflop_open", training.next_kind(all))
    end)

    it("shows completed over attempts and the accuracy as a badge on each drill", function()
        local rows = blocks_of(training.page({}, load("training"), t), "chevron_row")
        assert.are.equal(4, #rows)
        assert.are.equal("Pot odds", rows[1].title)
        assert.are.equal("9/12", rows[1].value)
        assert.are.equal("75%", rows[1].badge)
    end)

    it("marks a drill never tried as such, with no badge", function()
        local rows = blocks_of(training.page({}, load("training"), t), "chevron_row")
        assert.are.equal("Sin empezar", rows[2].value)
        assert.is_nil(rows[2].badge)
    end)

    it("sends each drill row to its own exercise", function()
        local rows = blocks_of(training.page({}, load("training"), t), "chevron_row")
        assert.are.same({ to = "drill", args = { kind = "equity_guess" } }, rows[4].go)
    end)

    it("puts a filled Seguir button first, aimed at the next unfinished drill", function()
        local page = training.page({}, progress_of({ pot_odds = { done = 12, correct = 9 } }), t)
        local follow = blocks_of(page, "button")[1]
        assert.are.equal("Seguir", follow.label)
        assert.are.equal("filled", follow.style)
        assert.are.equal("Te toca Abrir según la posición", follow.detail)
        assert.are.same({ to = "drill", args = { kind = "preflop_open" } }, follow.go)
    end)
end)
