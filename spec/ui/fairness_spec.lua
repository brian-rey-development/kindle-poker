local format = require("poker/ui/format")
local gallery = require("support/gallery")
local ladder = require("support/ladder")
local live_source = require("poker/ui/live_source")
local library = require("poker/ai/library")
local play_env = require("support/play_env")
local random_play = require("support/random_play")
local scan = require("support/scan")
local ui_env = require("support/ui_env")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local HIDDEN_KEYS = {
    "nickname", "profile_id", "profile", "difficulty", "style", "reason", "tweaks", "character_id",
}
local HIDDEN_WORDS = { "rock", "tag", "lag", "station", "maniac", "nit", "fish", "whale" }
local HANDS = 6
local PAGE_KEYS = { character_id = true, style = true }
local LANGUAGES = { "es", "en" }

local function public_texts()
    local texts, names = {}, {}
    for _, lang in ipairs(LANGUAGES) do
        for _, venue in ipairs(venues.all(lang)) do texts[venue.name], texts[venue.intro] = true, true end
        for _, character in ipairs(library.all(lang)) do
            texts[character.bio], texts[character.origin] = true, true
            names[#names + 1], names[#names + 2] = character.name, format.first_name(character.name)
        end
    end
    return texts, names
end

local PUBLIC_TEXTS, NAMES = public_texts()

local function without_names(value)
    return scan.without(scan.without(value, NAMES, " "):lower(), scan.BUSINESS_PHRASES, " ")
end

local function has_word(text, word)
    return text:lower():find("%f[%w\128-\255]" .. scan.escaped(word:lower()) .. "%f[^%w\128-\255]") ~= nil
end

local function style_words()
    local words = {}
    for _, character in ipairs(library.all()) do words[#words + 1] = character.profile_id end
    for _, word in ipairs(HIDDEN_WORDS) do words[#words + 1] = word end
    return words
end

local function hidden_words()
    local words = style_words()
    for _, character in ipairs(library.all()) do words[#words + 1] = character.nickname end
    return words
end

local WORDS = hidden_words()
local STYLE_WORDS = style_words()

local function text_leaks(text)
    if PUBLIC_TEXTS[text] then return {} end
    local out, stripped = {}, without_names(text)
    for _, word in ipairs(WORDS) do
        if has_word(stripped, word) then out[#out + 1] = "text " .. text .. " has " .. word end
    end
    return out
end

local function leaks_in(value, allowed)
    local found = ui_env.flatten(value)
    local leaks = {}
    for _, key in ipairs(HIDDEN_KEYS) do
        if found.keys[key] and not (allowed or {})[key] then leaks[#leaks + 1] = "key " .. key end
    end
    for _, text in ipairs(found.texts) do
        for _, leak in ipairs(text_leaks(text)) do leaks[#leaks + 1] = leak end
    end
    return leaks
end

local function authored_texts(lang)
    local out = {}
    for _, character in ipairs(library.all(lang)) do
        out[#out + 1] = { label = character.id, text = character.bio }
        out[#out + 1] = { label = character.id .. " origin", text = character.origin }
    end
    for _, venue in ipairs(venues.all(lang)) do
        out[#out + 1] = { label = venue.id, text = venue.name }
        out[#out + 1] = { label = venue.id .. " intro", text = venue.intro }
    end
    return out
end

describe("the ban on the word station", function()
    it("lets a bio name a gas station or a service station and still catches a calling station", function()
        assert.is_false(has_word(without_names("He runs a Gas Station near the port"), "station"))
        assert.is_false(has_word(without_names("A service station and a garage"), "station"))
        assert.is_true(has_word(without_names("Plays like a calling station"), "station"))
        assert.is_true(has_word(without_names("The station of the group"), "station"))
    end)
end)

describe("the texts written about opponents and venues", function()
    for _, lang in ipairs(LANGUAGES) do
        it("never name a style or a profile in " .. lang, function()
            local found = {}
            for _, item in ipairs(authored_texts(lang)) do
                for _, word in ipairs(STYLE_WORDS) do
                    if has_word(without_names(item.text), word) then
                        found[#found + 1] = item.label .. " has " .. word
                    end
                end
            end
            assert.are.same({}, found)
        end)
    end
end)

for _, lang in ipairs(LANGUAGES) do
    describe("what the player is allowed to know in " .. lang, function()
        local env

        setup(function() env = ui_env.for_language(lang) end)
        teardown(ui_env.reset)

        it("shows opponents at the table by name only, through whole hands", function()
            local models = ui_env.table_models(env, HANDS)
            assert.is_true(#models > HANDS)
            for _, model in ipairs(models) do
                assert.are.same({}, leaks_in(model))
                for _, seat in ipairs(model.seats) do assert.is_string(seat.name) end
            end
        end)

        it("keeps the bot's reason out of every event the table receives", function()
            local game = play_env.new_game(play_env.backend(20000))
            local run = assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
            local source = live_source.new(run, function() return false end)
            for _ = 1, 30 do
                local frame = source:advance()
                for _, event in ipairs(frame.turn.pending_events) do assert.is_nil(event.reason) end
                if frame.turn.legal then break end
            end
        end)

        it("keeps the library and every character card free of nickname, profile and difficulty", function()
            local game = ui_env.played_game(HANDS)
            local api = env.gateway(game)
            assert.are.same({}, leaks_in(env.page(api, "library"), PAGE_KEYS))
            for _, character in ipairs(library.all()) do
                local page = env.page(api, "character", { character_id = character.id })
                assert.are.same({}, leaks_in(page, PAGE_KEYS), character.id)
            end
        end)

        it("keeps every other hub page free of them too, hand by hand through a reviewed hand", function()
            local game = ui_env.played_game(HANDS)
            local api = env.gateway(game)
            local pages = {
                "home", "session_end", "career_over", "hall", "academy", "practice", "profile", "stats", "games",
                "history", "settings",
            }
            for _, name in ipairs(pages) do
                assert.are.same({}, leaks_in(env.page(api, name), PAGE_KEYS), name)
            end
            for _, venue_id in ipairs({ ladder.HOME, ladder.RAKED, ladder.TOURNAMENT, "westbourne_private" }) do
                assert.are.same({}, leaks_in(env.page(api, "venue", { venue_id = venue_id }), PAGE_KEYS), venue_id)
            end
            local record = game:records()[2]
            for street = 1, 4 do
                local nav = env.navigator(api, "hand", { id = record.id })
                for _ = 2, street do nav:press({ id = "street_next" }) end
                assert.are.same({}, leaks_in(nav:page(), PAGE_KEYS), "street " .. street)
            end
        end)

        it("keeps the stake offer from a real game free of them", function()
            local api = env.gateway(play_env.new_game(play_env.offered_backend("ch_001")))
            assert.are.same({}, leaks_in(env.page(api, "stake"), PAGE_KEYS))
            assert.are.same({}, leaks_in(env.page(api, "home"), PAGE_KEYS))
        end)

        it("keeps every scene of the gallery free of them, with career news and invitations", function()
            for _, entry in ipairs(gallery.scenes(env.source)) do
                assert.are.same({}, leaks_in(gallery.page_of(entry, env.t), PAGE_KEYS), entry.name)
            end
        end)

        it("hands the screens a character without the hidden fields", function()
            local api = env.gateway(ui_env.played_game(1))
            local data = api.load("library")
            for _, entry in ipairs(data.entries) do
                local character = entry.character
                for _, key in ipairs({ "nickname", "profile_id", "difficulty", "tweaks" }) do
                    assert.is_nil(character[key], key)
                end
            end
        end)

        it("saves no profile or reason in the hand history", function()
            local game = ui_env.played_game(HANDS)
            for _, record in ipairs(game:records()) do
                assert.are.same({}, leaks_in({ record.roster, record.events }, PAGE_KEYS))
            end
        end)
    end)
end
