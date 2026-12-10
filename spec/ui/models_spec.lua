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

    local function texts_of(data)
        local lines = {}
        for _, block in ipairs(blocks_of(home.page({}, data, t), "text")) do
            if block.ink ~= "mid" and not block.keep_next then lines[#lines + 1] = block.text end
        end
        return lines
    end

    it("puts the bankroll first with the stage and reputation, then the day and what the next stage needs", function()
        local page = home.page({}, load("home"), t)
        assert.are.equal("USD 785,00", page.blocks[1].value)
        assert.are.equal("Recreativo · Reputación 34", page.blocks[1].sub)
        local lines = texts_of(load("home"))
        assert.are.equal("Para ser Habitual local necesitás USD 2.000,00 de banca", lines[1])
        assert.are.equal("Miércoles, día 24 · 812 manos · pico USD 1.240,50", lines[#lines])
    end)

    it("tells the news with the name of who invited and the numbers of the result", function()
        local lines = texts_of(load("home"))
        assert.are.equal(4, #lines)
        assert.is_truthy(lines[2]:find("Terminaste en el puesto 4 de 36 en Sunday Deepstack del Ancla", 1, true))
        assert.are.equal("Julián Cáceres te invitó a su partida privada en Westbourne Private.", lines[3])
    end)

    it("shows no news once the days have passed", function()
        local data = home_data(function(d) d.career.day = d.career.day + 5 end)
        assert.are.equal(2, #texts_of(data))
    end)

    it("lists unlocked venues before locked ones, and a locked one still opens its page", function()
        local page = home.page({}, load("home"), t)
        local rows = blocks_of(page, "row")
        assert.are.equal("La Cocina de Marta", rows[1].title)
        assert.are.equal("USD 0,10/0,25", rows[1].trail)
        assert.are.equal("Buy-in USD 10,00 a USD 25,00", rows[1].detail)
        assert.are.same({ to = "venue", args = { venue_id = "home_game" } }, rows[1].go)
        local locked = find(page, function(block) return block.locked end)
        assert.are.equal("The Fremont Room", locked.title)
        assert.are.equal("USD 2.000,00", locked.trail)
        assert.are.same({ to = "venue", args = { venue_id = "fremont_room" } }, locked.go)
    end)

    it("names the missing reputation or the invitation when that is what blocks a venue", function()
        local data = home_data(function(d)
            d.career.peak_bankroll, d.career.bankroll = RICH, RICH
            d.career.unlocked_venues, d.career.invitations = {}, {}
            for _, venue in ipairs(d.venues) do
                d.career.unlocked_venues[venue.id] = not (venue.reputation or venue.invitation)
            end
        end)
        local details = {}
        for _, row in ipairs(blocks_of(home.page({}, data, t), "row")) do details[row.title] = row.detail end
        assert.are.equal("Pide reputación 60", details["Salón Dorado de Montecarlo"])
        assert.are.equal("Pide una invitación", details["Westbourne Private"])
    end)

    it("shows the next locked table and the next locked tournament and counts the rest", function()
        local page = home.page({}, load("home"), t)
        local locked, rows = 0, blocks_of(page, "row")
        for _, row in ipairs(rows) do
            if row.locked then locked = locked + 1 end
        end
        assert.are.equal(2, locked)
        local note = find(page, function(block) return block.ink == "mid" end)
        assert.are.equal("Y " .. (#load("home").venues - #rows) .. " más se abren a medida que avances", note.text)
    end)

    it("groups the venues under Mesas and Torneos and keeps the career for last", function()
        local page = home.page({}, load("home"), t)
        local labels = {}
        for _, block in ipairs(page.blocks) do
            if block.keep_next then labels[#labels + 1] = block.text end
        end
        assert.are.same({ "Mesas", "Torneos", "Tu carrera" }, labels)
    end)

    it("says when a tournament runs next, and that it costs nothing when someone stakes it", function()
        local function detail(data)
            local deepstack = function(block) return block.title == "Sunday Deepstack del Ancla" end
            return find(home.page({}, data, t), deepstack).detail
        end
        assert.are.equal("Torneo · entrada USD 100,00 · próximo domingo", detail(load("home")))
        local venue = venues.get("sunday_deepstack")
        local data = home_data(function(d) d.career.day = venue.weekday end)
        assert.are.equal("Torneo · entrada USD 100,00 · 36 jugadores", detail(data))
        data.career.stake = { phase = "active", backer = "ch_046", venue_id = venue.id, entry = venue.buy_in.min }
        assert.are.equal("Torneo · entrada Sin costo · 36 jugadores", detail(data))
    end)

    it("offers the table in progress as a filled button and the six entries in the dock", function()
        local page = home.page({}, load("home"), t)
        local resume = blocks_of(page, "button")[1]
        assert.are.equal("Seguir en Central Club", resume.label)
        assert.are.equal("Mano 24 · USD 98,40 en fichas", resume.detail)
        assert.are.equal(6, #page.dock.items)
        assert.are.equal("library", page.dock.items[1].go.to)
    end)

    it("makes sitting at the cheapest open table the main step when no table waits", function()
        local data = home_data(function(d) d.resume = nil end)
        local buttons = blocks_of(home.page({}, data, t), "button")
        assert.are.equal("Sentarse en La Cocina de Marta", buttons[1].label)
        assert.are.equal("filled", buttons[1].style)
        assert.are.same({ to = "venue", args = { venue_id = "home_game" } }, buttons[1].go)
        local rest = buttons[2]
        assert.are.equal("Descansar un día", rest.label)
        assert.are.equal("outline", rest.style)
        assert.are.equal("Pasa al jueves", rest.detail)
        assert.are.same({ effect = "rest" }, rest.go)
    end)

    it("makes resting the main step only when no table is affordable", function()
        local data = home_data(function(d)
            d.resume, d.career.bankroll = nil, 500
        end)
        local buttons = blocks_of(home.page({}, data, t), "button")
        assert.are.equal(1, #buttons)
        assert.are.equal("Descansar un día", buttons[1].label)
        assert.are.equal("filled", buttons[1].style)
    end)

    it("keeps the table in progress as the only filled button and leaves resting out of the way", function()
        local buttons = blocks_of(home.page({}, load("home"), t), "button")
        assert.are.equal("Seguir en Central Club", buttons[1].label)
        assert.are.equal("outline", buttons[2].style)
    end)

    it("puts a pending stake offer first, and says who pays the entry once it is accepted", function()
        local offered = home_data(function(d)
            d.resume = nil
            d.career.stake = { phase = "offered", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        local button = blocks_of(home.page({}, offered, t), "button")[1]
        assert.are.equal("Te ofrecen una entrada", button.label)
        assert.are.same({ to = "stake" }, button.go)
        offered.career.stake.phase = "active"
        assert.are.equal("Julián Cáceres paga tu entrada a Sunday Deepstack del Ancla. Se juega el domingo.",
            texts_of(offered)[4])
    end)

    it("says how much is missing for an unlocked venue the bankroll cannot afford", function()
        local data = home_data(function(d) d.career.bankroll = 1500 end)
        local rows = blocks_of(home.page({}, data, t), "row")
        assert.are.equal("Te faltan USD 5,00 para el buy-in", rows[2].detail)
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
        local hero = blocks_of(session_end.page({}, data, t), "hero")[1]
        assert.are.equal("+USD 28,50", hero.value)
        assert.are.equal("Llevaste USD 100,00 y volviste con USD 128,50", hero.sub)
        data.chips = 4000
        assert.are.equal("-USD 60,00", blocks_of(session_end.page({}, data, t), "hero")[1].value)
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

    it("shows the placement and the prize of a tournament", function()
        local facts = facts_of(tournament_data())
        assert.are.equal("4 de 36", facts["Puesto"])
        assert.are.equal(format.money(payouts.prize(venues.get("sunday_deepstack"), 4)), facts["Premio"])
    end)

    it("says that leaving a tournament cost the entry, with no placement to show", function()
        local data = tournament_data(function(d)
            d.placement, d.chips, d.forfeited = nil, 0, true
        end)
        local page = session_end.page({}, data, t)
        assert.is_nil(facts_of(data)["Puesto"])
        assert.are.equal("Perdiste la entrada y no cobraste premio.", blocks_of(page, "hero")[1].sub)
    end)

    it("shows what the backer took from the prize", function()
        local data = tournament_data(function(d)
            d.backer, d.backer_share = "ch_046", 500
        end)
        local facts = facts_of(data)
        assert.are.equal("USD 5,00", facts["Para Julián Cáceres"])
        assert.are.equal(format.money(payouts.prize(venues.get("sunday_deepstack"), 4) + 500), facts["Premio total"])
        assert.is_nil(facts["Premio"])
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
        assert.are.equal("Si la rechazás, la carrera termina.", texts[8])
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
        assert.are.same({ ["bb/100"] = "+4,8", VPIP = "26%", PFR = "19%", ["Agresión"] = "2,4", WTSD = "27%",
            ["Precisión"] = "71%" }, values)
        data.metrics = { hands = 0 }
        assert.are.equal("-", blocks_of(stats.page({}, data, t), "stat")[1].value)
    end)

    it("accumulates winnings and thins long series to a drawable size", function()
        assert.are.same({ 100, 50, 150 }, stats.cumulative({ 100, -50, 100 }))
        local long = stats.cumulative(demo_career.series())
        local thin = stats.thin(long)
        assert.are.equal(240, #thin)
        assert.are.equal(long[1], thin[1])
        assert.are.equal(long[#long], thin[#thin])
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
    it("flips a preference through an effect and has no language row", function()
        local data = load("settings")
        local page = settings.page({}, data, t)
        local rows = blocks_of(page, "row")
        assert.are.equal("Sí", rows[1].trail)
        assert.are.equal(2, #rows)
        local _, outcome = settings.press({}, data, "toggle:coach")
        assert.are.same({ effect = "set_preference", key = "coach", value = false }, outcome)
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
