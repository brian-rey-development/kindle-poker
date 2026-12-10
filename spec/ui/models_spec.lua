local career_over = require("poker/ui/models/career_over")
local demo_career = require("support/demo/career")
local demo_gateway = require("support/demo/gateway")
local drill_model = require("poker/ui/models/drill")
local hand_model = require("poker/ui/models/hand")
local home = require("poker/ui/models/home")
local format = require("poker/ui/format")
local payouts = require("poker/career/payouts")
local stake_model = require("poker/ui/models/stake")
local translator = require("support/demo/translator")
local library = require("poker/ui/models/library")
local replay = require("poker/ui/models/replay")
local session_end = require("poker/ui/models/session_end")
local settings = require("poker/ui/models/settings")
local series = require("poker/ui/models/series")
local stats = require("poker/ui/models/stats")
local venue_model = require("poker/ui/models/venue")
local venues = require("poker/career/venues")

local t = translator.new("es")
local gateway = demo_gateway.new()
local RICH = 1000000000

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

local function find(page, predicate)
    for _, block in ipairs(page.blocks) do
        if predicate(block) then return block end
    end
    return nil
end

describe("home", function()
    local function home_data(change)
        local data = load("home")
        if change then change(data) end
        return data
    end

    local function rows_of(data, view)
        local page = home.page(home.initial({ view = view }), data, t)
        local out = {}
        for _, row in ipairs(blocks_of(page, "chevron_row")) do out[row.title] = row end
        return out
    end

    it("opens with the title, the bankroll and the stage bar, and keeps the exit header", function()
        local page = home.page(home.initial({}), load("home"), t)
        assert.are.equal("CARRERA DE PÓKER", page.header.title)
        assert.are.equal("Salir", page.back)
        assert.are.equal("USD 785,00", blocks_of(page, "amount")[1].value)
        assert.are.equal("39%", blocks_of(page, "segments")[1].value_text)
        assert.are.equal(4, #page.dock.items)
    end)

    it("offers the table in progress as the session card", function()
        local card = blocks_of(home.page(home.initial({}), load("home"), t), "session")[1]
        assert.are.equal("Central Club", card.title)
        assert.are.equal("Mano 24", card.left)
        assert.are.same({ effect = "resume" }, card.go)
    end)

    it("keeps resting and the venue list one tap away", function()
        local pair = blocks_of(home.page(home.initial({}), load("home"), t), "button_row")[1]
        assert.are.same({ effect = "rest" }, pair.buttons[2].go)
        assert.are.same({ to = "home", args = { view = "venues" } }, pair.buttons[1].go)
    end)

    it("puts a pending stake offer first", function()
        local offered = home_data(function(d)
            d.resume = nil
            d.career.stake = { phase = "offered", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        local card = blocks_of(home.page(home.initial({}), offered, t), "session")[1]
        assert.are.equal("Te ofrecen una entrada", card.title)
        assert.are.same({ to = "stake" }, card.go)
    end)

    it("lists every venue in the full list, with the reason when one is out of reach", function()
        local rows = rows_of(load("home"), "venues")
        assert.are.equal("Ciegas USD 0,10/0,25 · mín. USD 10,00", rows["La Cocina de Marta"].subtitle)
        assert.are.same({ to = "venue", args = { venue_id = "home_game" } }, rows["La Cocina de Marta"].go)
        assert.are.equal("Necesitás USD 2.000,00 de banca", rows["The Fremont Room"].subtitle)
        assert.is_true(rows["The Fremont Room"].dim)
    end)

    it("says how much is missing for an unlocked venue the bankroll cannot afford", function()
        local rows = rows_of(home_data(function(d) d.career.bankroll = 1500 end), "venues")
        assert.are.equal("Te faltan USD 5,00 para el buy-in", rows["The Westbury Arms"].subtitle)
    end)
end)

describe("venue sheet", function()
    local function sheet(venue_id, bankroll, change)
        local data = load("venue", { venue_id = venue_id })
        data.career.bankroll = bankroll or data.career.bankroll
        data.career.unlocked_venues[venue_id] = true
        if change then change(data) end
        return data, venue_model.initial({}, data)
    end

    it("starts at 100 big blinds clamped to the venue and the bankroll", function()
        local home_game = venues.get("home_game")
        local _, rich = sheet("home_game", RICH)
        assert.are.equal(home_game.buy_in.max, rich.amount)
        local central = venues.get("central_club")
        local _, short = sheet("central_club", central.buy_in.min + 100)
        assert.are.equal(central.buy_in.min + 100, short.amount)
    end)

    it("steps by ten big blinds, never below the minimum or above what the bankroll covers", function()
        local venue = venues.get("westbury_arms")
        local step = venue.big_blind * 10
        local top = venue.buy_in.min + 2 * step
        local data, state = sheet("westbury_arms", top)
        assert.are.equal(top, state.amount)
        local down = venue_model.press(state, data, "buyin_down")
        assert.are.equal(top - step, down.amount)
        assert.are.equal(venue.buy_in.min, venue_model.press(down, data, "buyin_down").amount)
        assert.are.equal(venue.buy_in.min, venue_model.press({ amount = venue.buy_in.min }, data, "buyin_down").amount)
        assert.are.equal(top, venue_model.press({ amount = top - 1 }, data, "buyin_up").amount)
    end)

    it("shows what stays in the bankroll and sits down with the chosen amount", function()
        local venue = venues.get("central_club")
        local data, state = sheet("central_club", 78500)
        local page = venue_model.page(state, data, t)
        local stepper = blocks_of(page, "stepper")[1]
        assert.are.equal(format.money(venue.buy_in.max), stepper.value)
        assert.are.equal("Te quedan " .. format.money(78500 - venue.buy_in.max) .. " en la banca", stepper.sub)
        assert.are.equal("Sentarse con " .. format.money(venue.buy_in.max), page.footer[1].label)
        local _, outcome = venue_model.press(state, data, "sit")
        assert.are.same({ effect = "sit", venue_id = venue.id, amount = venue.buy_in.max }, outcome)
    end)

    it("blocks sitting when the bankroll is under the minimum and says by how much", function()
        local venue = venues.get("central_club")
        local data, state = sheet("central_club", 900)
        local page = venue_model.page(state, data, t)
        assert.is_nil(page.footer)
        assert.are.equal(0, #blocks_of(page, "stepper"))
        local warning = find(page, function(block) return block.text and block.text:find("Te faltan") end)
        local missing = format.money(venue.buy_in.min - 900)
        assert.are.equal("Te faltan " .. missing .. " para sentarte. Tu banca es de USD 9,00.", warning.text)
    end)

    it("has no stepper for a tournament, and lists the field, the paid places and the day", function()
        local venue = venues.get("sunday_deepstack")
        local data, state = sheet(venue.id, 90000, function(d) d.career.day = venue.weekday end)
        local page = venue_model.page(state, data, t)
        assert.are.equal(0, #blocks_of(page, "stepper"))
        assert.are.equal("Entrar por " .. format.money(venue.buy_in.min), page.footer[1].label)
        local facts = {}
        for _, fact in ipairs(blocks_of(page, "fact")) do facts[fact.label] = fact.value end
        assert.are.equal(venue.field .. ", pagan " .. payouts.places(venue), facts["Jugadores"])
        assert.are.equal("domingo", facts["Día"])
    end)

    it("closes a tournament on the days it does not run and says when it opens", function()
        local data, state = sheet("sunday_deepstack", 90000)
        local page = venue_model.page(state, data, t)
        assert.is_nil(page.footer)
        assert.is_truthy(find(page, function(block) return block.text == "Hoy no se juega. Próximo domingo." end))
        assert.are.same(state, (venue_model.press(state, data, "sit")))
    end)

    it("lists what is still missing for a locked venue and offers no seat", function()
        local data, state = sheet("montecarlo_high_roller", RICH, function(d)
            d.career.unlocked_venues.montecarlo_high_roller = false
        end)
        local page = venue_model.page(state, data, t)
        assert.is_nil(page.footer)
        assert.is_truthy(find(page, function(block) return block.text == "Reputación 60, tenés 34" end))
        local _, outcome = venue_model.press(state, data, "sit")
        assert.is_nil(outcome)
    end)

    it("asks for an invitation when the venue is private, and says who gave it once it comes", function()
        local data, state = sheet("westbourne_private", RICH, function(d)
            d.career.unlocked_venues.westbourne_private, d.career.reputation = false, 40
            d.career.invitations = {}
        end)
        local missing = venue_model.page(state, data, t)
        local needs = "La invitación de un habitual que juegue acá"
        assert.is_truthy(find(missing, function(block) return block.text == needs end))
        data.career.invitations.westbourne_private, data.career.unlocked_venues.westbourne_private = "ch_046", true
        local invited = venue_model.page(state, data, t)
        assert.is_truthy(find(invited, function(block)
            return block.label == "Invitación" and block.value == "Julián Cáceres"
        end))
        assert.is_not_nil(invited.footer)
    end)

    it("enters a staked tournament with no amount, because someone else paid", function()
        local data, state = sheet("sunday_deepstack", 900, function(d)
            local venue = d.venue
            d.career.day = venue.weekday
            d.career.stake = { phase = "active", backer = "ch_046", venue_id = venue.id, entry = venue.buy_in.min }
        end)
        local page = venue_model.page(state, data, t)
        assert.are.equal("Entrar con la entrada paga", page.footer[1].label)
        local _, outcome = venue_model.press(state, data, "sit")
        assert.are.same({ effect = "sit", venue_id = "sunday_deepstack", amount = 0 }, outcome)
    end)

    it("names a few regulars you met and counts the rest as unknown", function()
        local data, state = sheet("home_game")
        local page = venue_model.page(state, data, t)
        local names = find(page, function(block) return block.text and block.text:find(" más$") end)
        assert.is_truthy(names)
        local rake_data = load("venue", { venue_id = "westbury_arms" })
        local rake = find(venue_model.page(venue_model.initial({}, rake_data), rake_data, t), function(block)
            return block.label == "Rake"
        end)
        local westbury = venues.get("westbury_arms")
        assert.are.equal(westbury.rake.percent .. "%, tope " .. format.money(westbury.rake.cap), rake.value)
    end)
end)

describe("session end", function()
    it("reports the net of the session against what was brought to the table", function()
        local data = load("session_end")
        assert.are.equal(2850, session_end.net(data))
        assert.are.equal("Ganaste USD 28,50 en Central Club",
            blocks_of(session_end.page({}, data, t), "heading")[1].text)
        data.chips = 4000
        assert.are.equal("Perdiste USD 60,00 en Central Club",
            blocks_of(session_end.page({}, data, t), "heading")[1].text)
    end)

    local function tournament_data(change)
        local data = load("session_end")
        data.venue = venues.get("sunday_deepstack")
        data.bought_in, data.players, data.placement = data.venue.buy_in.min, data.venue.field, 4
        data.chips = payouts.prize(data.venue, 4)
        if change then change(data) end
        return data
    end

    local function facts_of(data)
        local out = {}
        for _, fact in ipairs(blocks_of(session_end.page({}, data, t), "fact")) do out[fact.label] = fact.value end
        return out
    end

    it("shows the placement in the title and the entry and prize of a tournament", function()
        local data = tournament_data()
        assert.are.equal("Terminaste N.º 4 de 36 en " .. data.venue.name,
            blocks_of(session_end.page({}, data, t), "heading")[1].text)
        local prize = payouts.prize(venues.get("sunday_deepstack"), 4)
        assert.are.equal(format.money(data.venue.buy_in.min) .. " / " .. format.money(prize),
            facts_of(data)["Entrada y premio"])
    end)

    it("says that leaving a tournament cost the entry, with no placement to show", function()
        local data = tournament_data(function(d)
            d.placement, d.chips, d.forfeited = nil, 0, true
        end)
        local page = session_end.page({}, data, t)
        assert.is_nil(facts_of(data)["Entrada y premio"])
        assert.are.equal("Perdiste la entrada y no cobraste premio.", blocks_of(page, "heading")[1].sub)
    end)

    it("shows what the backer took from the prize", function()
        local data = tournament_data(function(d)
            d.backer, d.backer_share = "ch_046", 500
        end)
        local facts = facts_of(data)
        assert.are.equal("USD 5,00", facts["Para Julián Cáceres"])
        assert.are.equal(format.money(payouts.prize(venues.get("sunday_deepstack"), 4) + 500), facts["Premio total"])
        assert.is_nil(facts["Entrada y premio"])
    end)

    it("goes to the offer when someone offers a stake, and to the end when the career is over", function()
        local offered = tournament_data(function(d) d.stake_offered = true end)
        assert.are.same({ reset = "stake" }, session_end.page({}, offered, t).footer[1].go)
        offered.over = true
        assert.are.same({ reset = "career_over" }, session_end.page({}, offered, t).footer[1].go)
    end)
end)

describe("stake offer", function()
    it("names the backer and the tournament, what the player pays and keeps, and the rules", function()
        local page = stake_model.page({}, load("stake"), t)
        local texts = {}
        for _, block in ipairs(blocks_of(page, "text")) do texts[#texts + 1] = block.text end
        assert.are.equal("Una oportunidad de Julián Cáceres", blocks_of(page, "heading")[1].text)
        assert.are.equal("Propuesta privada", texts[1])
        assert.are.equal("Sunday Deepstack del Ancla", texts[3])
        assert.are.equal("domingo · 36 jugadores", texts[4])
        local values = {}
        for _, fact in ipairs(blocks_of(page, "fact")) do values[fact.label] = fact.value end
        assert.are.equal("USD 100,00", values["Entrada que paga Julián"])
        assert.are.equal("USD 0,00", values["Tu aporte"])
        assert.are.equal("50%", values["Tu parte del premio"])
        assert.are.equal("Si ganás USD 1.000,00, te llevás USD 500,00 y Julián USD 500,00.", texts[6])
        assert.are.equal("Si no cobrás premio, no le debés nada.", texts[7])
        assert.are.equal("Tu banca ya no alcanza para ninguna mesa. Si la rechazás, la carrera termina.", texts[8])
        assert.are.same({ effect = "decline_stake" }, page.footer[1].go)
        assert.are.same({ effect = "accept_stake" }, page.footer[2].go)
    end)
end)

describe("career over", function()
    it("summarises the career and names who busted you most, breaking ties by id", function()
        assert.are.same({ "ch_002", 4 }, { career_over.top_buster({ ch_002 = 4, ch_004 = 2 }) })
        assert.are.same({ "ch_001", 3 }, { career_over.top_buster({ ch_002 = 3, ch_001 = 3 }) })
        local page = career_over.page({}, load("career_over"), t)
        local facts = blocks_of(page, "fact")
        local values = {}
        for _, fact in ipairs(facts) do values[fact.label] = fact.value end
        assert.are.equal("USD 1.240,50", values["Banca máxima"])
        assert.are.equal("USD 312,00", values["Pozo más grande"])
        assert.are.equal("14 días", values["Días que aguantaste"])
        assert.are.equal("Michael Turner, 4 veces", values["Quien más te fundió"])
        assert.are.equal("new_career", page.footer[2].go.effect)
    end)

    it("copes with a career nobody busted", function()
        local data = load("career_over")
        data.summary.busted_by = {}
        local facts = blocks_of(career_over.page({}, data, t), "fact")
        assert.are.equal("Nadie en particular", facts[#facts].value)
    end)
end)

describe("library", function()
    it("shows met characters first with their record and hides the rest behind ??? and the venue", function()
        local page = library.page({}, load("library"), t)
        local rows = blocks_of(page, "row")
        assert.are.equal(100, #rows)
        local met_count = 0
        for _ in pairs(load("library").met) do met_count = met_count + 1 end
        assert.are.equal("Conocés a " .. met_count .. " de 100", page.blocks[1].sub)
        assert.is_truthy(rows[1].go)
        assert.is_truthy(rows[1].trail:find("USD"))
        local locked = rows[#rows]
        assert.are.equal("???", locked.title)
        assert.is_nil(locked.go)
        assert.is_nil(locked.trail)
        assert.is_truthy(locked.detail:find("^Aparece en "))
        assert.is_truthy(rows[met_count].go)
        assert.are.equal("???", rows[met_count + 1].title)
        assert.is_truthy(rows[met_count + 1].detail:find("^Aparece en "))
    end)

    it("shows who the character is, your record and only what you saw of how they play", function()
        local data = load("character", { character_id = "ch_004" })
        local page = require("poker/ui/models/character").page({}, data, t)
        local values = {}
        for _, fact in ipairs(blocks_of(page, "fact")) do values[fact.label] = fact.value end
        assert.are.equal("22 años", values["Edad"])
        assert.are.equal("+USD 11,76", values["Resultado"])
        assert.are.equal("18", values["Manos vistas"])
        assert.are.equal("33%", values["Entra a jugar (VPIP)"])
        assert.are.equal("2,1", values["Agresión"])
        assert.is_nil(values["Dificultad"])
        local small = find(page, function(block) return block.text and block.text:find("^Pocas manos") end)
        assert.is_not_nil(small)
    end)

    it("says so when you have not seen this character play yet", function()
        local data = load("character", { character_id = "ch_004" })
        data.observed = { hands = 0 }
        local page = require("poker/ui/models/character").page({}, data, t)
        assert.is_not_nil(find(page, function(block) return block.text and block.text:find("^Todavía no jugaste") end))
        assert.is_nil(find(page, function(block) return block.label == "Entra a jugar (VPIP)" end))
    end)
end)

describe("training", function()
    local data = load("drill", { kind = "pot_odds" })

    it("answers with the correct number and the explanation, and keeps a tally across drills", function()
        local state = drill_model.initial({ done = 3, correct = 2 }, data)
        local question = drill_model.page(state, data, t)
        assert.are.equal(2, #blocks_of(question, "button"))
        local after = drill_model.press(state, data, "opt:call")
        assert.are.equal("feedback", after.phase)
        assert.are.equal(4, after.done)
        assert.are.equal(3, after.correct)
        local feedback = drill_model.page(after, data, t)
        local texts = {}
        for _, block in ipairs(blocks_of(feedback, "text")) do texts[#texts + 1] = block.text end
        assert.is_truthy(table.concat(texts, "|"):find("Correcto", 1, true))
        assert.is_truthy(table.concat(texts, "|"):find("La respuesta era pagar", 1, true))
        assert.is_truthy(table.concat(texts, "|"):find("21%", 1, true))
        local _, outcome = drill_model.press(after, data, "next")
        assert.are.same({ effect = "next_drill", kind = "pot_odds", done = 4, correct = 3 }, outcome)
    end)

    it("counts a wrong answer without raising the correct tally and ignores a second tap", function()
        local state = drill_model.initial({}, data)
        local wrong = drill_model.press(state, data, "opt:fold")
        assert.are.equal(1, wrong.done)
        assert.are.equal(0, wrong.correct)
        assert.are.equal(wrong, drill_model.press(wrong, data, "opt:call"))
    end)
end)

describe("stats", function()
    it("formats the metrics with one decimal for ratios and percent for rates, and a dash when missing", function()
        local data = load("stats")
        local page = stats.page({}, data, t)
        local values = {}
        for _, block in ipairs(blocks_of(page, "stat")) do values[block.label] = block.value end
        for _, block in ipairs(blocks_of(page, "bar")) do values[block.label] = block.value_text end
        assert.are.same({ ["USD por 100 manos"] = "+USD 55,12", VPIP = "26%", PFR = "19%", ["Agresión"] = "2,4",
            WTSD = "27%", ["Precisión"] = "71%" }, values)
        data.metrics = { hands = 0 }
        assert.are.equal("-", blocks_of(stats.page({}, data, t), "stat")[1].value)
    end)

end)

describe("series", function()
    it("accumulates winnings, with an opening point when asked", function()
        assert.are.same({ 100, 50, 150 }, series.running({ 100, -50, 100 }))
        assert.are.same({ 0, 100, 50, 150 }, series.running({ 100, -50, 100 }, 0))
    end)

    it("thins long series to a drawable size and keeps both ends", function()
        local long = series.running(demo_career.series())
        local thin = series.thin(long)
        assert.are.equal(240, #thin)
        assert.are.equal(long[1], thin[1])
        assert.are.equal(long[#long], thin[#thin])
    end)

    it("writes the last value always and the range from two points on", function()
        local spec = { caption = "ui.stats.chart", before = 6 }
        local chart = series.chart(t, series.running({ 300, -500, 100 }), spec)
        assert.are.equal("+USD 3,00", chart.max_text)
        assert.are.equal("-USD 2,00", chart.min_text)
        assert.are.equal("-USD 1,00", chart.last_text)
        local single = series.chart(t, { 300 }, spec)
        assert.are.equal("+USD 3,00", single.last_text)
        assert.is_nil(single.max_text)
    end)
end)

describe("hand replay", function()
    local record = require("support/demo/records").hand_record()

    it("walks the hand street by street with the pot at the close of each one", function()
        local run = replay.build(record, 1)
        assert.are.equal(4, #run.streets)
        assert.are.same({ 350, 1550, 1550, 2450 }, {
            run.streets[1].pot, run.streets[2].pot, run.streets[3].pot, run.streets[4].pot })
        assert.are.equal(3, #run.streets[2].board)
        assert.are.equal(-750, run.net)
    end)

    it("attaches the coach verdict to the street where the decision happened", function()
        local data = { record = record }
        local flop = hand_model.page({ street = 2 }, data, t)
        local decision = find(flop, function(block) return block.text and block.text:find("^Elegiste") end)
        assert.are.equal("Elegiste pagar. Decisión dudosa.", decision.text)
        local last = hand_model.page({ street = 4 }, data, t)
        local final = find(last, function(block) return block.text and block.text:find("^Perdiste") end)
        assert.are.equal("Perdiste USD 7,50", final.text)
    end)

    it("never steps past the first or last street", function()
        local data = { record = record }
        assert.are.equal(1, hand_model.press({ street = 1 }, data, "street_prev").street)
        assert.are.equal(4, hand_model.press({ street = 4 }, data, "street_next").street)
        assert.are.equal(3, hand_model.press({ street = 2 }, data, "street_next").street)
    end)
end)

describe("settings", function()
    local function data_with(language, table_open)
        return { preferences = { coach = true, pause = true, language = language }, table_open = table_open }
    end

    it("flips a preference through an effect", function()
        local data = load("settings")
        local page = settings.page({}, data, t)
        local rows = blocks_of(page, "row")
        assert.are.equal("Sí", rows[1].trail)
        assert.are.equal(3, #rows)
        local _, outcome = settings.press({}, data, "toggle:coach")
        assert.are.same({ effect = "set_preference", key = "coach", value = false }, outcome)
    end)

    it("shows the language row with its current choice", function()
        local rows = blocks_of(settings.page({}, data_with("es"), t), "row")
        assert.are.equal("Idioma / Language", rows[3].title)
        assert.are.equal("Español", rows[3].trail)
        assert.are.equal("Automático", blocks_of(settings.page({}, data_with("auto"), t), "row")[3].trail)
        assert.are.equal("English", blocks_of(settings.page({}, data_with("en"), t), "row")[3].trail)
        assert.are.equal("Automático", blocks_of(settings.page({}, load("settings"), t), "row")[3].trail)
    end)

    it("cycles auto, es and en through the preference effect", function()
        local expected = { auto = "es", es = "en", en = "auto" }
        for current, following in pairs(expected) do
            local _, outcome = settings.press({}, data_with(current), "cycle:language")
            assert.are.same({ effect = "set_preference", key = "language", value = following }, outcome)
        end
    end)

    it("blocks the language while a table is open and says why", function()
        local data = data_with("auto", true)
        local state, outcome = settings.press({}, data, "cycle:language")
        assert.is_nil(outcome)
        assert.are.same({}, state)
        local row = blocks_of(settings.page({}, data, t), "row")[3]
        assert.are.equal("Salí de la mesa para cambiar el idioma.", row.detail)
    end)
end)

describe("welcome", function()
    it("states the start bankroll, the ruin rule, the first table and the training, with one way forward", function()
        local welcome = require("poker/ui/models/welcome")
        local page = welcome.page({}, load("welcome"), t)
        local texts = {}
        for _, block in ipairs(blocks_of(page, "text")) do texts[#texts + 1] = block.text end
        assert.is_truthy(texts[3]:find("USD 10,00", 1, true))
        assert.is_truthy(texts[3]:find("termina para siempre", 1, true))
        assert.is_truthy(texts[5]:find("La Cocina de Marta", 1, true))
        assert.is_truthy(texts[7]:find("pot odds y equity", 1, true))
        assert.are.equal(1, #page.footer)
        assert.are.equal("Empezar", page.footer[1].label)
        assert.are.same({ effect = "welcome_done" }, page.footer[1].go)
    end)
end)

describe("display names", function()
    it("keeps surname first names whole and shortens the rest", function()
        assert.are.equal("Jung Ha-rin", format.first_name("Jung Ha-rin"))
        assert.are.equal("Rocío", format.first_name("Rocío Ferrante"))
    end)

    it("tells apart seated players who share a first name", function()
        local names = format.table_names({
            { seat = 1, name = "Felipe Aranda" }, { seat = 2, name = "Felipe Arriagada" },
            { seat = 3, name = "Rocío Ferrante" }, { seat = 4, name = "Seo Tae-gyu" },
        })
        assert.are.equal("Felipe Ara.", names[1])
        assert.are.equal("Felipe Arr.", names[2])
        assert.are.equal("Rocío", names[3])
        assert.are.equal("Seo Tae-gyu", names[4])
    end)
end)
