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

local function card_of(page)
    return of_kind(page, "button")[1]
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
    it("answers where I am first, with the stage, the day, the reputation and the bar to the next stage", function()
        local blocks = page_of().blocks
        assert.are.equal("Recreativo", blocks[1].text)
        assert.are.equal("Día 24 · miércoles · Reputación 34", blocks[2].text)
        assert.are.equal("bar", blocks[3].kind)
        assert.are.equal("Te faltan USD 1.215,00 para Habitual local", blocks[3].note)
    end)

    it("then shows the bankroll large, and the last session only when there was one", function()
        local hero = of_kind(page_of(), "hero")[1]
        assert.are.equal("USD 785,00", hero.value)
        assert.is_nil(hero.sub)
        local won = of_kind(page_of(function(d)
            d.last_session = { venue_id = "central_club", bought_in = 10000, chips = 14520, hands = 30 }
        end), "hero")[1]
        assert.are.equal("+USD 45,20 en la última sesión", won.sub)
        local lost = of_kind(page_of(function(d)
            d.last_session = { venue_id = "central_club", bought_in = 10000, chips = 7000, hands = 30 }
        end), "hero")[1]
        assert.are.equal("-USD 30,00 en la última sesión", lost.sub)
    end)

    it("keeps the exit header and a dock with Jugadores in place of Biblioteca", function()
        local page = page_of()
        assert.are.equal("Salir", page.back)
        assert.are.equal("Jugadores", page.dock.items[1].label)
        assert.are.equal(6, #page.dock.items)
    end)

    it("never needs a pager, because the dashboard has a fixed short list of rows", function()
        local rows = of_kind(page_of(), "chevron_row")
        assert.is_true(#rows <= 3)
        assert.are.equal("Ver todas las mesas", rows[#rows].title)
        assert.are.same({ to = "home", args = { view = "venues" } }, rows[#rows].go)
    end)

    it("offers one filled button, the open table first, and a tournament row that is not the same venue", function()
        local page = page_of()
        assert.are.equal(1, #of_kind(page, "button"))
        assert.are.equal("Seguir en Central Club", card_of(page).label)
        assert.are.equal("Domingo · 36 jugadores · entrada USD 100,00",
            rows_by_title(page)["Sunday Deepstack del Ancla"].subtitle)
        assert.are.same({ effect = "rest" }, rows_by_title(page)["Descansar un día"].go)
    end)

    it("puts a pending stake proposal first and hides resting until it is answered", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.stake = { phase = "offered", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        assert.are.same({ to = "stake" }, card_of(page).go)
        assert.is_nil(rows_by_title(page)["Descansar un día"])
    end)

    it("offers an invitation that is open and affordable ahead of the tables", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.bankroll, d.career.peak_bankroll = RICH, RICH
            d.career.unlocked_venues.westbourne_private = true
        end)
        assert.are.equal("Aceptar la invitación a Westbourne Private", card_of(page).label)
        assert.are.same({ to = "venue", args = { venue_id = "westbourne_private" } }, card_of(page).go)
    end)

    it("offers today's tournament when the bankroll covers it", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.day = d.career.day + SUNDAY_OFFSET
        end)
        assert.are.equal("Anotarte en Sunday Deepstack del Ancla", card_of(page).label)
        assert.are.equal("Torneo · entrada USD 100,00 · 36 jugadores", card_of(page).detail)
    end)

    it("falls back to the best table the bankroll supports and lists the next tournament with its weekday", function()
        local page = page_of(without_table)
        assert.are.equal("Sentarse en Central Club", card_of(page).label)
        assert.are.same({ to = "venue", args = { venue_id = "central_club" } }, card_of(page).go)
        assert.is_truthy(rows_by_title(page)["Sunday Deepstack del Ancla"])
    end)

    it("makes resting the filled step when nothing is playable", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.bankroll = 500
        end)
        assert.are.equal("Descansar un día", card_of(page).label)
        assert.are.same({ effect = "rest" }, card_of(page).go)
    end)
end)

describe("home stage bar", function()
    local function bar_of(change)
        return page_of(change).blocks[3]
    end

    it("takes the ratio and the missing text from the same bankroll figure", function()
        local bar = bar_of()
        assert.is_true(math.abs(bar.ratio - 78500 / 200000) < 1e-9)
        assert.are.equal("Te faltan USD 1.215,00 para Habitual local", bar.note)
    end)

    it("moves with the current bankroll, not with the best one reached", function()
        local bar = bar_of(function(d) d.career.bankroll = 150000 end)
        assert.is_true(math.abs(bar.ratio - 0.75) < 1e-9)
        assert.are.equal("Te faltan USD 500,00 para Habitual local", bar.note)
    end)

    it("follows the reputation when it is the gate furthest away", function()
        local bar = bar_of(function(d)
            d.career.peak_bankroll, d.career.bankroll, d.career.reputation = 250000000, 250000000, 100
        end)
        assert.is_true(math.abs(bar.ratio - 0.5) < 1e-9)
        assert.are.equal("Te faltan 100 puntos de reputación para Élite", bar.note)
    end)

    it("fills the bar at the top stage", function()
        local bar = bar_of(function(d) d.career.peak_bankroll, d.career.bankroll = RICH, RICH end)
        assert.are.equal(1, bar.ratio)
        assert.are.equal("Ya llegaste a la etapa más alta", bar.note)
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
