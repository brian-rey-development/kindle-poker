local demo_gateway = require("support/demo/gateway")
local session_end = require("poker/ui/models/session_end")
local translator = require("support/demo/translator")

local t = translator.new("es")
local gateway = demo_gateway.new()
local BOUGHT_IN = 10000
local CARDS = { 51, 50 }

local function hand(id, net, hero_hand)
    return { id = id, hand_number = id, net = net, hero = CARDS, hero_hand = hero_hand }
end

local function data_of(chips, hands)
    local data = gateway.load("session_end")
    data.venue = demo_gateway.venue_by_id("westbury_arms")
    data.bought_in, data.chips, data.session_hands, data.hands = BOUGHT_IN, chips, hands, #hands
    return data
end

local function page_of(data)
    return session_end.page({}, data, t)
end

local function of_kind(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

local function facts_of(page)
    local out = {}
    for _, fact in ipairs(of_kind(page, "fact")) do out[fact.label] = fact.value end
    return out
end

describe("session end redesign", function()
    it("puts the result of the session in the title", function()
        local hands = { hand(1, 100) }
        local function title(chips) return of_kind(page_of(data_of(chips, hands)), "heading")[1].text end
        assert.are.equal("Ganaste USD 45,20 en The Westbury Arms", title(14520))
        assert.are.equal("Perdiste USD 60,00 en The Westbury Arms", title(4000))
        assert.are.equal("Quedaste igual en The Westbury Arms", title(BOUGHT_IN))
    end)

    it("charts the running result from zero over the hands of the session", function()
        local chart = of_kind(page_of(data_of(10500, { hand(1, 300), hand(2, -100), hand(3, 300) })), "chart")[1]
        assert.are.same({ 0, 300, 200, 500 }, chart.series)
        assert.are.equal("+USD 5,00", chart.last_text)
        assert.are.equal("+USD 5,00", chart.max_text)
    end)

    it("opens the best and the costliest hand in the replayer", function()
        local page = page_of(data_of(10500, { hand(7, 300, "pair"), hand(8, -900), hand(9, 1100, "flush") }))
        local rows = of_kind(page, "chevron_row")
        assert.are.equal("Mejor mano", rows[1].title)
        assert.are.same({ to = "hand", args = { id = 9 } }, rows[1].go)
        assert.are.equal("+USD 11,00", rows[1].value)
        assert.are.equal("Mano más cara", rows[2].title)
        assert.are.same({ to = "hand", args = { id = 8 } }, rows[2].go)
        assert.is_truthy(rows[1].subtitle:find("Color", 1, true))
    end)

    it("leaves out the costliest hand when no hand lost", function()
        local rows = of_kind(page_of(data_of(10300, { hand(1, 300), hand(2, 0) })), "chevron_row")
        assert.are.equal(1, #rows)
    end)

    it("summarizes buy-in, cash out, hands played and won, and bankroll", function()
        local facts = facts_of(page_of(data_of(14520, { hand(1, 100), hand(2, -50), hand(3, 200) })))
        assert.are.equal("USD 100,00 / USD 145,20", facts["Buy-in y salida"])
        assert.are.equal("3 manos, 2 ganadas", facts["Manos jugadas"])
        assert.is_truthy(facts["Tu banca ahora"])
    end)

    it("offers a review of the session hands and a way home", function()
        local page = page_of(data_of(14520, { hand(1, 100) }))
        local button = of_kind(page, "button")[1]
        assert.are.equal("Revisar manos de la sesión", button.label)
        assert.are.same({ to = "history" }, button.go)
        assert.are.equal("Volver al inicio", page.footer[1].label)
        assert.are.same({ reset = "home" }, page.footer[1].go)
    end)

    it("still renders when the hands of the session are not available", function()
        local data = data_of(14520, {})
        data.session_hands = nil
        local page = page_of(data)
        assert.are.equal(0, #of_kind(page, "chart"))
        assert.are.equal(0, #of_kind(page, "chevron_row"))
        assert.are.equal(0, #of_kind(page, "button"))
        assert.are.equal("Ganaste USD 45,20 en The Westbury Arms", of_kind(page, "heading")[1].text)
    end)

    it("shows the placement in the title of a tournament and the prize in the summary", function()
        local data = data_of(250000, { hand(1, 100) })
        data.venue = demo_gateway.venue_by_id("european_open")
        data.bought_in, data.players, data.placement = data.venue.buy_in.min, 36, 4
        assert.are.equal("Terminaste N.º 4 de 36 en " .. data.venue.name, of_kind(page_of(data), "heading")[1].text)
        assert.is_truthy(facts_of(page_of(data))["Entrada y premio"])
    end)
end)
