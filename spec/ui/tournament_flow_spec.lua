local koreader_stub = require("support/koreader_stub")
local play_env = require("support/play_env")
local random_play = require("support/random_play")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local VENUE = venues.get("sunday_deepstack")
local RICH = 20 * VENUE.buy_in.min
local MAX_HOME_PAGES = 6

local function texts_of(menu)
    local out = {}
    for _, item in ipairs(menu.item_table) do out[#out + 1] = item.text end
    return out
end

describe("a tournament on KOReader's screens", function()
    local ko, app, backend

    setup(function()
        ko = koreader_stub.install()
        rawset(_G, "G_reader_settings", { readSetting = function() return "es_ES" end })
        backend = play_env.rich_backend(RICH, VENUE.weekday)
        local env = play_env.deps(backend)
        env.koreader_language = "es"
        app = require("poker/ui/app").open(env)
    end)

    teardown(function()
        rawset(_G, "G_reader_settings", nil)
    end)

    local function open_venue_sheet()
        for _ = 1, MAX_HOME_PAGES do
            local opened = ko.driver.tap(ko.driver.top(), function(control)
                return control.go and control.go.args and control.go.args.venue_id == VENUE.id
            end)
            if opened then return end
            assert.is_true(ko.driver.tap(ko.driver.top(), "page_next"))
        end
        error("the tournament is not on the home pages")
    end

    local function sit_in_tournament()
        open_venue_sheet()
        assert.is_true(ko.driver.tap(ko.driver.top(), "sit"))
        return ko.driver.top()
    end

    it("shows how many players are left and how many are paid in the header of the table", function()
        local table_window = sit_in_tournament()
        assert.are.equal("poker_table", table_window.name)
        local header = table_window.model.header
        assert.are.equal("Quedan 36 de 36 · Pagan 7", header.field_text)
        assert.is_truthy(header.text:find("^Nivel 1"))
    end)

    it("asks twice before leaving, and playing on keeps the table", function()
        local window = ko.driver.top()
        assert.is_true(ko.driver.tap(window, "menu"))
        ko.driver.select(ko.driver.top(), "Salir de la mesa")
        local menu = ko.driver.top()
        assert.are.same({ "Si sales ahora pierdes la entrada y no cobras premio.", "Abandonar el torneo",
            "Seguir jugando" }, texts_of(menu))
        assert.is_not_nil(app.game:career().seated)
        ko.driver.select(menu, "Seguir jugando")
        assert.are.equal("poker_table", ko.driver.top().name)
        assert.is_not_nil(app.game:career().seated)
    end)

    it("forfeits the entry and shows the result once the player confirms", function()
        assert.is_true(ko.driver.tap(ko.driver.top(), "menu"))
        ko.driver.select(ko.driver.top(), "Salir de la mesa")
        ko.driver.select(ko.driver.top(), "Abandonar el torneo")
        assert.are.equal("poker_page", ko.driver.top().name)
        assert.is_nil(app.game:career().seated)
        assert.is_true(app.game:last_session().forfeited)
        assert.are.equal(RICH - VENUE.buy_in.min, app.game:career().bankroll)
    end)
end)
