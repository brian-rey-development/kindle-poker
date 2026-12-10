local demo_gateway = require("support/demo/gateway")
local home = require("poker/ui/models/home")
local translator = require("support/demo/translator")

local t = translator.new("es")
local gateway = demo_gateway.new()
local RICH = 1000000000
local SUNDAY_OFFSET = 4
local ALL = { view = "venues" }

local function data_with(change)
    local data = gateway.load("home")
    if change then change(data) end
    return data
end

local function page_of(change, state)
    return home.page(state or home.initial({}), data_with(change), t)
end

local function of_kind(page, kind)
    local out = {}
    for _, block in ipairs(page.blocks) do
        if block.kind == kind then out[#out + 1] = block end
    end
    return out
end

local function rows_by_title(page)
    local out = {}
    for _, row in ipairs(of_kind(page, "chevron_row")) do out[row.title] = row end
    return out
end

local function all_rows(change)
    return rows_by_title(page_of(change, home.initial(ALL)))
end

local function without_table(data)
    data.resume = nil
end

describe("home as a career dashboard", function()
    it("matches the mockup from the top, with the title, the day and the bankroll", function()
        local page = page_of()
        assert.are.equal("CARRERA DE PÓKER", page.header.title)
        assert.are.equal("Salir", page.back)
        local pair = of_kind(page, "pair")[1]
        assert.are.equal("DÍA 24", pair.left)
        assert.are.equal("Miércoles", pair.right)
        local amount = of_kind(page, "amount")[1]
        assert.are.equal("BANCA TOTAL", amount.label)
        assert.are.equal("USD 785,00", amount.value)
    end)

    it("shows the category and the reputation in two columns", function()
        local columns = of_kind(page_of(), "columns")[1]
        assert.are.same({ label = "CATEGORÍA", value = "Recreativo" }, columns.left)
        assert.are.same({ label = "REPUTACIÓN", value = "34" }, columns.right)
    end)

    it("opens the open table as the session in progress with a continue button", function()
        local card = of_kind(page_of(), "session")[1]
        assert.are.equal("current", card.caption)
        assert.are.equal("Central Club", card.title)
        assert.are.equal("Mano 24", card.left)
        assert.are.equal("USD 98,40 en fichas", card.right)
        assert.are.equal("Continuar jugando →", card.action)
        assert.are.same({ effect = "resume" }, card.go)
    end)

    it("offers explore and rest side by side, and rest says what day comes next", function()
        local pair = of_kind(page_of(), "button_row")[1]
        assert.are.equal("Explorar mesas", pair.buttons[1].label)
        assert.are.same({ to = "home", args = { view = "venues" } }, pair.buttons[1].go)
        assert.are.equal("Descansar", pair.buttons[2].label)
        assert.are.equal("Avanzar al jueves", pair.buttons[2].detail)
        assert.are.same({ effect = "rest" }, pair.buttons[2].go)
    end)

    it("ends with a tab bar where Carrera is selected and Más opens the other entries", function()
        local dock = page_of().dock
        assert.are.equal("tab_bar", dock.kind)
        local labels = {}
        for index, item in ipairs(dock.items) do labels[index] = item.label end
        assert.are.same({ "Carrera", "Jugadores", "Entrenar", "Más" }, labels)
        assert.is_true(dock.items[1].selected)
        assert.are.same({ to = "library" }, dock.items[2].go)
        assert.are.same({ to = "training" }, dock.items[3].go)
        local more = home.page(home.initial({ view = "more" }), data_with(), t)
        local titles = {}
        for _, row in ipairs(of_kind(more, "chevron_row")) do titles[#titles + 1] = row.title end
        assert.are.same({ "Estadísticas", "Historial", "Salón de la fama", "Ajustes" }, titles)
        assert.is_true(more.dock.items[4].selected)
    end)

    it("shows the last session only inside the card flow of the dashboard and never needs a hero", function()
        assert.are.equal(0, #of_kind(page_of(), "hero"))
    end)

    it("puts a pending stake proposal first and disables resting until it is answered", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.stake = { phase = "offered", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        local card = of_kind(page, "session")[1]
        assert.are.equal("next", card.caption)
        assert.are.same({ to = "stake" }, card.go)
        assert.is_true(of_kind(page, "button_row")[1].buttons[2].disabled)
    end)

    it("offers an invitation that is open and affordable ahead of the tables", function()
        local card = of_kind(page_of(function(d)
            without_table(d)
            d.career.bankroll, d.career.peak_bankroll = RICH, RICH
            d.career.unlocked_venues.westbourne_private = true
        end), "session")[1]
        assert.are.equal("Westbourne Private", card.title)
        assert.are.equal("Aceptar →", card.action)
        assert.are.same({ to = "venue", args = { venue_id = "westbourne_private" } }, card.go)
    end)

    it("offers today's tournament when the bankroll covers it", function()
        local card = of_kind(page_of(function(d)
            without_table(d)
            d.career.day = d.career.day + SUNDAY_OFFSET
        end), "session")[1]
        assert.are.equal("Sunday Deepstack del Ancla", card.title)
        assert.are.equal("Hoy · 36 jugadores", card.left)
        assert.are.equal("Entrada USD 100,00", card.right)
        assert.are.equal("Anotarme →", card.action)
    end)

    it("falls back to the best table the bankroll supports, keeping venue_id on its action", function()
        local card = of_kind(page_of(without_table), "session")[1]
        assert.are.equal("PRÓXIMA OPORTUNIDAD", t("ui.home.caption." .. card.caption))
        assert.are.equal("Central Club", card.title)
        assert.are.equal("Jugar →", card.action)
        assert.are.same({ to = "venue", args = { venue_id = "central_club" } }, card.go)
    end)

    it("makes resting the card when nothing is playable", function()
        local card = of_kind(page_of(function(d)
            without_table(d)
            d.career.bankroll = 500
        end), "session")[1]
        assert.are.equal("Descansar →", card.action)
        assert.are.same({ effect = "rest" }, card.go)
    end)
end)

describe("home stage bar", function()
    local function bar_of(change)
        return of_kind(page_of(change), "segments")[1]
    end

    it("takes the percent, the bar and the text from the same bankroll figure", function()
        local bar = bar_of()
        assert.is_true(math.abs(bar.ratio - 78500 / 200000) < 1e-9)
        assert.are.equal("39%", bar.value_text)
        assert.are.equal("Próxima categoría · Habitual local", bar.label)
        assert.are.equal("Banca requerida · USD 2.000,00", bar.note)
    end)

    it("moves with the current bankroll, not with the best one reached", function()
        local bar = bar_of(function(d) d.career.bankroll = 150000 end)
        assert.are.equal("75%", bar.value_text)
    end)

    it("follows the reputation when it is the gate furthest away", function()
        local bar = bar_of(function(d)
            d.career.peak_bankroll, d.career.bankroll, d.career.reputation = 250000000, 250000000, 100
        end)
        assert.is_true(math.abs(bar.ratio - 0.5) < 1e-9)
        assert.are.equal("Reputación requerida · 200", bar.note)
    end)

    it("fills the bar at the top stage", function()
        local bar = bar_of(function(d) d.career.peak_bankroll, d.career.bankroll = RICH, RICH end)
        assert.are.equal(1, bar.ratio)
        assert.are.equal("Ya llegaste a la etapa más alta", bar.label)
    end)
end)

describe("the full venue list", function()
    it("is its own page with a back button and one row per venue", function()
        local data = data_with()
        local page = home.page(home.initial(ALL), data, t)
        assert.are.equal("venues", page.id)
        assert.is_true(page.back == true)
        assert.are.equal(#data.venues, #of_kind(page, "chevron_row"))
    end)

    it("compares the venues in one line each and keeps go.args.venue_id on every row", function()
        local rows = all_rows()
        assert.are.equal("Ciegas USD 0,10/0,25 · mín. USD 10,00", rows["La Cocina de Marta"].subtitle)
        assert.are.same({ to = "venue", args = { venue_id = "home_game" } }, rows["La Cocina de Marta"].go)
        assert.are.equal("Domingo · 36 jugadores · entrada USD 100,00", rows["Sunday Deepstack del Ancla"].subtitle)
    end)

    it("shows why a venue is out of reach without hiding it", function()
        local rows = all_rows()
        assert.are.equal("Necesitás USD 2.000,00 de banca", rows["The Fremont Room"].subtitle)
        assert.is_true(rows["The Fremont Room"].dim)
        local short = all_rows(function(d) d.career.bankroll = 1500 end)
        assert.are.equal("Te faltan USD 5,00 para el buy-in", short["The Westbury Arms"].subtitle)
    end)

    it("names the missing reputation or the invitation when that is what blocks a venue", function()
        local rows = all_rows(function(d)
            d.career.peak_bankroll, d.career.bankroll = RICH, RICH
            d.career.unlocked_venues, d.career.invitations = {}, {}
            for _, venue in ipairs(d.venues) do
                d.career.unlocked_venues[venue.id] = not (venue.reputation or venue.invitation)
            end
        end)
        assert.are.equal("Reputación 60", rows["Salón Dorado de Montecarlo"].subtitle)
        assert.are.equal("Solo con invitación", rows["Westbourne Private"].subtitle)
    end)

    it("marks the tournament that runs today and says it is free when a backer pays", function()
        local rows = all_rows(function(d)
            d.career.day = 28
            d.career.stake = { phase = "active", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        assert.are.equal("Hoy", rows["Sunday Deepstack del Ancla"].badge)
        assert.are.equal("Domingo · 36 jugadores · entrada Sin costo", rows["Sunday Deepstack del Ancla"].subtitle)
    end)
end)
