local demo_gateway = require("support/demo/gateway")
local ladder = require("support/ladder")
local play_env = require("support/play_env")
local random_play = require("support/random_play")
local session_end = require("poker/ui/models/session_end")
local ui_env = require("support/ui_env")
local translator = require("support/demo/translator")

random_play.install_evaluator()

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
        assert.are.same(CARDS, rows[1].cards)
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
        assert.are.equal("Revisar manos de la sesión", page.footer[1].label)
        assert.are.same({ to = "history" }, page.footer[1].go)
        assert.are.equal("Volver al inicio", page.footer[2].label)
        assert.are.same({ reset = "home" }, page.footer[2].go)
    end)

    it("still renders when the hands of the session are not available", function()
        local data = data_of(14520, {})
        data.session_hands = nil
        local page = page_of(data)
        assert.are.equal(0, #of_kind(page, "chart"))
        assert.are.equal(0, #of_kind(page, "chevron_row"))
        assert.are.equal(1, #page.footer)
        assert.are.equal("Ganaste USD 45,20 en The Westbury Arms", of_kind(page, "heading")[1].text)
    end)

    it("shows the placement in the title of a tournament and the prize in the summary", function()
        local data = data_of(250000, { hand(1, 100) })
        data.venue = demo_gateway.venue_by_id("european_open")
        data.bought_in, data.players, data.placement = data.venue.buy_in.min, 36, 4
        assert.are.equal("Terminaste N.º 4 de 36 en " .. data.venue.name, of_kind(page_of(data), "heading")[1].text)
        assert.is_truthy(facts_of(page_of(data))["Entrada y premio"])
    end)

    it("ends the chart on the result of the session when the hand nets add up to it", function()
        local data = data_of(14520, { hand(1, 3000), hand(2, -2000), hand(3, 3520) })
        local chart = of_kind(page_of(data), "chart")[1]
        assert.are.equal(session_end.net(data), chart.series[#chart.series])
        assert.are.equal("+USD 45,20", chart.last_text)
    end)

    it("shows the reputation change as a row", function()
        local data = data_of(14520, { hand(1, 100) })
        data.reputation_gain = 3
        assert.are.equal("+3", facts_of(page_of(data))["Reputación"])
        data.reputation_gain = 0
        assert.is_nil(facts_of(page_of(data))["Reputación"])
    end)
end)

describe("session end over a real game", function()
    local function stand_up(game, hands)
        local run = assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
        local policy = play_env.policy(3, "mixed")
        for _ = 1, hands do
            play_env.play_hand(run, policy)
            if run:is_over() or not run:next_hand() then break end
        end
        game:close_table(run)
        return run.run_id
    end

    it("keeps the run id of the session and only the hands of that run", function()
        local game = play_env.new_game(play_env.backend(20000))
        local first = stand_up(game, 3)
        local second = stand_up(game, 2)
        assert.are_not.equal(first, second)
        assert.are.equal(second, game:last_session().run_id)
        local data = ui_env.gateway(game).load("session_end")
        assert.are.equal(game:last_session().hands, #data.session_hands)
        local ids = {}
        for _, hand_summary in ipairs(data.session_hands) do ids[#ids + 1] = hand_summary.run_id end
        for _, run_id in ipairs(ids) do assert.are.equal(second, run_id) end
    end)
end)
