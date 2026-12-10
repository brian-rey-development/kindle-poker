local demo_gateway = require("support/demo/gateway")
local home = require("poker/ui/models/home")
local translator = require("support/demo/translator")
local venues = require("poker/career/venues")

local t = translator.new("es")
local gateway = demo_gateway.new()
local RICH = 1000000000
local SUNDAY_OFFSET = 4

local function data_with(change)
    local data = gateway.load("home")
    if change then change(data) end
    return data
end

local function page_of(change)
    return home.page({}, data_with(change), t)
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

local function without_table(data)
    data.resume = nil
end

describe("home as an operations center", function()
    it("opens with the bankroll, the day and a bar toward the next stage with what is missing", function()
        local page = page_of()
        local status, bar = page.blocks[1], page.blocks[2]
        assert.are.equal("stat", status.kind)
        assert.are.equal("USD 785,00", status.value)
        assert.are.equal("Día 24 · Miércoles · Recreativo · Reputación 34", status.note)
        assert.are.equal("bar", bar.kind)
        assert.are.equal("Próxima etapa · Habitual local", bar.label)
        assert.are.equal("Te faltan USD 759,50 de banca", bar.note)
        assert.is_true(bar.ratio > 0 and bar.ratio < 1)
    end)

    it("fills the bar at the top stage", function()
        local bar = page_of(function(d) d.career.peak_bankroll = RICH end).blocks[2]
        assert.are.equal(1, bar.ratio)
        assert.is_nil(bar.note)
    end)

    it("keeps the exit header and the dock, with Jugadores in place of Biblioteca", function()
        local page = page_of()
        assert.are.equal("Salir", page.back)
        local labels = {}
        for index, item in ipairs(page.dock.items) do labels[index] = item.label end
        assert.are.same({ "Jugadores", "Entrenamiento", "Estadísticas", "Historial", "Salón de la fama", "Ajustes" },
            labels)
    end)

    it("offers a single highlighted opportunity and resumes an open table before anything else", function()
        local page = page_of(function(d)
            d.career.stake = { phase = "offered", backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
        end)
        assert.are.equal(1, #of_kind(page, "button"))
        assert.are.equal("Seguir en Central Club", card_of(page).label)
        assert.are.equal("filled", card_of(page).style)
        assert.are.same({ to = "stake" }, rows_by_title(page)["Te ofrecen una entrada"].go)
    end)

    it("puts a pending stake proposal ahead of a tournament or a table", function()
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

    it("offers today's tournament when the bankroll covers it, and says what it costs", function()
        local deepstack = venues.get("sunday_deepstack")
        local page = page_of(function(d)
            without_table(d)
            d.career.day = d.career.day + SUNDAY_OFFSET
        end)
        assert.are.equal("Anotarte en Sunday Deepstack del Ancla", card_of(page).label)
        assert.are.equal("Torneo · entrada USD 100,00 · 36 jugadores", card_of(page).detail)
        assert.are.same({ to = "venue", args = { venue_id = deepstack.id } }, card_of(page).go)
    end)

    it("falls back to the best table the bankroll supports and keeps resting as a secondary row", function()
        local page = page_of(without_table)
        assert.are.equal("Sentarse en Central Club", card_of(page).label)
        local rest = rows_by_title(page)["Descansar un día"]
        assert.are.same({ effect = "rest" }, rest.go)
        assert.are.equal("Pasa al jueves", rest.value)
    end)

    it("makes resting the highlighted step when nothing is playable", function()
        local page = page_of(function(d)
            without_table(d)
            d.career.bankroll = 500
        end)
        assert.are.equal("Descansar un día", card_of(page).label)
        assert.are.same({ effect = "rest" }, card_of(page).go)
    end)

    it("compares the venues in one line each and keeps go.args.venue_id on every row", function()
        local rows = rows_by_title(page_of())
        local marta = rows["La Cocina de Marta"]
        assert.are.equal("Ciegas USD 0,10/0,25 · buy-in mínimo USD 10,00", marta.subtitle)
        assert.are.same({ to = "venue", args = { venue_id = "home_game" } }, marta.go)
        local deepstack = rows["Sunday Deepstack del Ancla"]
        assert.are.equal("Domingo · 36 jugadores · entrada USD 100,00", deepstack.subtitle)
    end)

    it("shows why a venue is out of reach without hiding it", function()
        local rows = rows_by_title(page_of())
        assert.are.equal("Necesitás USD 2.000,00 de banca", rows["The Fremont Room"].subtitle)
        assert.is_true(rows["The Fremont Room"].dim)
        assert.are.same({ to = "venue", args = { venue_id = "fremont_room" } }, rows["The Fremont Room"].go)
        local short = rows_by_title(page_of(function(d) d.career.bankroll = 1500 end))
        assert.are.equal("Te faltan USD 5,00 para el buy-in", short["The Westbury Arms"].subtitle)
    end)

    it("names the missing reputation or the invitation when that is what blocks a venue", function()
        local rows = rows_by_title(page_of(function(d)
            d.career.peak_bankroll, d.career.bankroll = RICH, RICH
            d.career.unlocked_venues, d.career.invitations = {}, {}
            for _, venue in ipairs(d.venues) do
                d.career.unlocked_venues[venue.id] = not (venue.reputation or venue.invitation)
            end
        end))
        assert.are.equal("Reputación 60", rows["Salón Dorado de Montecarlo"].subtitle)
        assert.are.equal("Solo con invitación", rows["Westbourne Private"].subtitle)
    end)

    it("marks the tournament that runs today and says it is free when a backer pays", function()
        local deepstack = venues.get("sunday_deepstack")
        local rows = rows_by_title(page_of(function(d)
            d.career.day = deepstack.weekday + 7 * 3
            d.career.stake = { phase = "active", backer = "ch_046", venue_id = deepstack.id,
                entry = deepstack.buy_in.min }
        end))
        assert.are.equal("Hoy", rows["Sunday Deepstack del Ancla"].badge)
        assert.are.equal("Domingo · 36 jugadores · entrada Sin costo", rows["Sunday Deepstack del Ancla"].subtitle)
    end)
end)
