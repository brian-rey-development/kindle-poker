local characters_en = require("poker/ai/data/characters_en")
local drills = require("poker/coach/drills")
local gateway = require("poker/ui/gateway")
local library = require("poker/ai/library")
local overlay = require("poker/core/overlay")
local play_env = require("support/play_env")
local rng = require("poker/core/rng")
local stats_summary = require("poker/stats/summary")
local ladder = require("support/ladder")
local venues = require("poker/career/venues")
local venues_en = require("poker/career/data/venues_en")

local FIRST_CHARACTER, FIRST_VENUE = "ch_001", "home_game"

describe("overlay", function()
    it("returns nothing for a module that does not exist", function()
        assert.is_nil(overlay.optional("poker/no/such/data"))
    end)

    it("does not hide a translation file that is broken", function()
        package.preload["poker.test.broken"] = function() error("boom") end
        local ok, err = pcall(overlay.optional, "poker.test.broken")
        package.preload["poker.test.broken"] = nil
        assert.is_false(ok)
        assert.is_truthy(tostring(err):find("boom", 1, true))
    end)

    it("copies an item with its patch and leaves the item and the patches alone", function()
        local base = { id = "a", name = "uno", kind = "x" }
        local patched = overlay.apply(base, { a = { name = "one" } })
        assert.are.same({ id = "a", name = "one", kind = "x" }, patched)
        assert.are.equal("uno", base.name)
        assert.are_not.equal(base, patched)
    end)

    it("keeps the base item when there is no patch for it or no patches at all", function()
        local base = { id = "a", name = "uno" }
        assert.are.equal(base, overlay.apply(base, { b = { name = "two" } }))
        assert.are.equal(base, overlay.apply(base, nil))
        assert.is_nil(overlay.apply(nil, {}))
    end)
end)

describe("library in English", function()
    it("overlays the origin and bio on a copy and keeps the base data in Spanish", function()
        local base, english = library.get(FIRST_CHARACTER), library.get(FIRST_CHARACTER, "en")
        assert.are.equal(characters_en[FIRST_CHARACTER].bio, english.bio)
        assert.are.equal(characters_en[FIRST_CHARACTER].origin, english.origin)
        assert.are_not.equal(base.bio, english.bio)
        assert.are.equal(base.profile_id, english.profile_id)
        assert.are.equal(base, library.get(FIRST_CHARACTER))
    end)

    it("returns the base data for Spanish and for a language with no translation", function()
        local base = library.get(FIRST_CHARACTER)
        assert.are.equal(base, library.get(FIRST_CHARACTER, "es"))
        assert.are.equal(base, library.get(FIRST_CHARACTER, "fr"))
        assert.are.equal(#library.all(), #library.all("fr"))
    end)

    it("translates the whole list and the table of a venue in the same order", function()
        local base, english = library.all(), library.all("en")
        assert.are.equal(#base, #english)
        for index, character in ipairs(english) do
            assert.are.equal(base[index].id, character.id)
            assert.are.equal(characters_en[character.id].bio, character.bio)
        end
        local at_venue = library.for_venue(FIRST_VENUE, "en")
        assert.is_true(#at_venue > 0)
        assert.are.equal(characters_en[at_venue[1].id].bio, at_venue[1].bio)
    end)

    it("shares the resolved profile between a character and its copy", function()
        local base, english = library.get(FIRST_CHARACTER), library.get(FIRST_CHARACTER, "en")
        assert.are.equal(library.profile_for(base), library.profile_for(english))
    end)
end)

describe("venues in English", function()
    it("overlays the name and intro and keeps the numbers", function()
        local base, english = venues.get(FIRST_VENUE), venues.get(FIRST_VENUE, "en")
        assert.are.equal(venues_en[FIRST_VENUE].name, english.name)
        assert.are.equal(venues_en[FIRST_VENUE].intro, english.intro)
        assert.are.equal(base.big_blind, english.big_blind)
        assert.are_not.equal(base.name, english.name)
        assert.are.equal(base, venues.get(FIRST_VENUE, "es"))
    end)

    it("lists every venue in the base order", function()
        local base, english = venues.all(), venues.all("en")
        assert.are.equal(#base, #english)
        for index, venue in ipairs(english) do
            assert.are.equal(base[index].id, venue.id)
            assert.are.equal(venues_en[venue.id].name, venue.name)
        end
        assert.is_nil(venues.get("no_such_venue", "en"))
    end)
end)

describe("the gateway with a language", function()
    local function open(lang)
        local game = play_env.new_game(play_env.backend(20000))
        local api = gateway.new({
            game = game, library = library, venues = venues, drills = drills, metrics = stats_summary,
            language = lang, new_rng = function() return rng.new(1) end,
        })
        return api, game
    end

    it("loads venues and characters in that language", function()
        local api = open("en")
        local venue = assert(api.load("venue", { venue_id = FIRST_VENUE }))
        assert.are.equal(venues_en[FIRST_VENUE].name, venue.venue.name)
        assert.are.equal(characters_en[venue.characters[1].id].bio, venue.characters[1].bio)
        local character = assert(api.load("character", { character_id = FIRST_CHARACTER }))
        assert.are.equal(characters_en[FIRST_CHARACTER].origin, character.character.origin)
        assert.are.equal(venues_en[FIRST_VENUE].name, api.load("home").rows[1].venue.name)
    end)

    it("shows the venue name of an open table in that language and not the saved one", function()
        local api, game = open("en")
        assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
        assert.are.equal(venues_en[ladder.HOME].name, api.load("home").resume.venue_name)
    end)

    it("keeps Spanish when no language is given", function()
        local api = open(nil)
        assert.are.equal(venues.get(FIRST_VENUE).name, api.load("venue", { venue_id = FIRST_VENUE }).venue.name)
    end)
end)
