local ladder = require("support/ladder")
local random_play = require("support/random_play")
local ui_env = require("support/ui_env")

random_play.install_evaluator()

local SCREENS = {
    { "home" }, { "venue", { venue_id = ladder.HOME } }, { "career_over" }, { "hall" }, { "library" },
    { "academy" }, { "practice" }, { "profile" }, { "module", { module = "01" } },
    { "lesson", { module = "01", number = 1 } }, { "puzzle", { mode = "skill", family = "pot_odds" } },
    { "stats" }, { "history" }, { "settings" },
}
local HANDS = 8

describe("the gateway over a real game", function()
    local game = ui_env.played_game(HANDS)
    local api = ui_env.gateway(game)

    it("builds every screen from what the game really holds", function()
        for _, entry in ipairs(SCREENS) do
            local page = ui_env.page(api, entry[1], entry[2])
            assert.is_table(page.blocks, entry[1])
        end
    end)

    it("looks characters up by id and never merges the whole library for a screen", function()
        local real = require("poker/ai/library")
        local counting = setmetatable({ all = function() error("the whole library was merged") end },
            { __index = real })
        local env = ui_env.for_language("en")
        local lean = require("poker/ui/gateway").new({
            game = game, library = counting, venues = env.venues,
            metrics = require("poker/stats/metrics"), t = env.t, language = "en",
        })
        for _, name in ipairs({ "home", "session_end", "hall", "career_over" }) do
            assert.is_not_nil(lean.load(name))
        end
        ui_env.reset()
        local by_id = lean.load("home").by_id
        assert.is_string(by_id.ch_001.name)
        assert.is_nil(by_id.ch_001.nickname)
        assert.is_nil(by_id.nobody)
    end)

    it("gives the history ring back once the stats, history and character screens are built", function()
        local released = 0
        local release = game.release_history
        game.release_history = function(self) released = released + 1; return release(self) end
        api.load("stats")
        api.load("history")
        api.load("character", { character_id = "ch_001" })
        game.release_history = nil
        assert.are.equal(3, released)
    end)

    it("shows the session that just ended, with the bankroll as it is now", function()
        local page = ui_env.page(api, "session_end")
        local values = {}
        for _, block in ipairs(page.blocks) do
            if block.kind == "fact" then values[block.label] = block.value end
        end
        assert.is_truthy(values["Tu banca ahora"])
        assert.is_truthy(values["Manos jugadas"])
    end)

    it("lists the hands played, newest first, and opens one of them", function()
        local summaries = api.load("history").summaries
        assert.is_true(#summaries >= 2)
        assert.is_true(summaries[1].id > summaries[2].id)
        local hand = ui_env.page(api, "hand", { id = summaries[1].id })
        assert.are.equal("hand", hand.id)
        local missing, err = api.load("hand", { id = 99999 })
        assert.is_nil(missing)
        assert.are.equal("unknown_hand", err.code)
    end)

    it("keeps what the hand screen reads from the coach review, on the street where the decision was made", function()
        local record = game:records()[2]
        assert.is_true(#record.review > 0)
        local streets = {}
        local nav = ui_env.navigator(api, "hand", { id = record.id })
        local street
        repeat
            street = nav:frame().state.street
            for _, block in ipairs(nav:page().blocks) do
                if block.text and block.text:find("^Elegiste") then streets[#streets + 1] = block.text end
            end
            nav:press({ id = "street_next" })
        until nav:frame().state.street == street
        assert.are.equal(#record.review, #streets)
        for _, review in ipairs(record.review) do
            assert.is_number(review.equity)
            assert.is_number(review.pot_odds)
            assert.is_string(review.verdict)
        end
    end)

    it("tells what you saw of a character who sat at your table, and nothing about one who did not", function()
        local seen = game:records()[1].roster[2].character_id
        assert.is_true(api.load("character", { character_id = seen }).observed.hands >= 1)
        local known = {}
        for _, entry in ipairs(api.load("library").entries) do known[entry.character.id] = entry.record end
        assert.is_not_nil(known[seen])
        assert.are.equal(0, api.load("character", { character_id = "ch_100" }).observed.hands)
    end)

    it("saves a preference, starts a new career and leaves the hub for a table", function()
        assert.is_nil(api.effects.set_preference({ key = "coach", value = true }))
        assert.is_true(game:preferences().coach)
        local sit = api.effects.sit({ venue_id = ladder.HOME, amount = ladder.HOME_BUY_IN })
        local outcome = { venue_id = ladder.HOME, amount = ladder.HOME_BUY_IN }
        assert.are.same({ exit = true, result = { sit = outcome } }, sit)
        assert.are.same({ reset = "home" }, api.effects.new_career({}))
        assert.are.equal(0, game:career().hands)
    end)

    it("refuses a screen it does not know", function()
        local data, err = api.load("nowhere")
        assert.is_nil(data)
        assert.are.equal("unknown_screen", err.code)
    end)
end)

describe("the buy-in the screens quote", function()
    -- A new career always has the home game open, so only a made up one tells the two possible rules apart.
    it("is the one that ends a career, the cheapest among the unlocked venues", function()
        local without_home = { unlocked_venues = { westbury_arms = true, central_club = true } }
        local api = ui_env.gateway({
            career = function() return without_home end,
            summary = function() return { busted_by = {} } end,
        })
        local expected = require("poker/career/venues").get("westbury_arms").buy_in.min
        assert.are.equal(expected, api.load("welcome").minimum_buy_in)
        assert.are.equal(expected, api.load("career_over").minimum_buy_in)
    end)
end)
