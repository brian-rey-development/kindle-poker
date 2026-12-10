local demo_frames = require("support/demo/frames")
local format = require("poker/ui/format")
local library = require("poker/ai/library")
local random_play = require("support/random_play")
local screens = require("support/demo/screens")
local ui_env = require("support/ui_env")
local venues = require("poker/career/venues")

random_play.install_evaluator()

local SHOWN = 80
local SPANISH_LETTERS = "[\195][\129\137\141\147\154\145\161\169\173\179\186\177]"
local SPANISH_MARKS = { "\194\191", "\194\161" }
local LANGUAGE_ROW = "Espa\195\177ol"
local MIDDLE_DOT = "\194\183"
local SPANISH_WORDS = {
    "de", "del", "la", "las", "el", "que", "con", "para", "por", "una", "pero", "como", "muy", "tu", "tus", "se",
    "mesa", "mano", "manos", "fichas", "ganas", "vos",
}
local ENGLISH_WORDS = {
    "the", "and", "with", "your", "you", "table", "hand", "hands", "chips", "of", "is", "are", "for", "this", "that",
}
-- Poker terms that Spanish players say in English. None of them is in the lists above.
local SPANISH_KEEPS_ENGLISH = {
    "pot odds", "equity", "all-in", "bluff", "call", "fold", "check", "raise", "flop", "board",
}

local function escaped(text)
    return (text:gsub("%W", "%%%0"))
end

local function without(text, phrases)
    for _, phrase in ipairs(phrases) do text = text:gsub(escaped(phrase), " ") end
    return text
end

local function longest_first(list)
    table.sort(list, function(a, b) return #a > #b end)
    return list
end

local function person_names()
    local seen, out = {}, {}
    local people = { unpack(library.all()) }
    for _, seat in ipairs(demo_frames.frames()[1].session.roster) do people[#people + 1] = seat end
    for _, person in ipairs(people) do
        for _, word in ipairs({ person.name, format.first_name(person.name) }) do
            if not seen[word] then seen[word], out[#out + 1] = true, word end
        end
    end
    return longest_first(out)
end

local PEOPLE = person_names()

-- Names that stay as they are in both languages: the cities of the characters, which keep their own accents, and the
-- names of the venues in the language of the screen.
local function proper_names(lang)
    local out = { "Las Vegas", "El Paso" }
    for _, character in ipairs(library.all("en")) do out[#out + 1] = character.origin:match("^[^,]+") end
    for _, venue in ipairs(venues.all(lang)) do out[#out + 1] = venue.name end
    return longest_first(out)
end

local function words_of(text)
    local plain = text:lower():gsub(MIDDLE_DOT, " "):gsub("[%.,;:!?%(%)\"/%%%+%-]", " ")
    return " " .. plain .. " "
end

local function has_any(text, words)
    local padded = words_of(text)
    local found = {}
    for _, word in ipairs(words) do
        if padded:find(" " .. word .. " ", 1, true) then found[#found + 1] = word end
    end
    return found
end

local function accents_in(text)
    if text:find(SPANISH_LETTERS) then return true end
    for _, mark in ipairs(SPANISH_MARKS) do
        if text:find(mark, 1, true) then return true end
    end
    return false
end

local function wrong_language(texts, lang)
    local own_names = proper_names(lang)
    local found = {}
    for index, text in ipairs(texts.texts) do
        local plain = without(without(text, PEOPLE), own_names)
        local bad
        if lang == "en" then
            bad = accents_in(without(plain, { LANGUAGE_ROW })) or #has_any(plain, SPANISH_WORDS) > 0
        else
            bad = #has_any(without(plain, SPANISH_KEEPS_ENGLISH), ENGLISH_WORDS) > 0
        end
        if bad then found[#found + 1] = texts.name .. " [" .. texts.keys[index] .. "]: " .. text:sub(1, SHOWN) end
    end
    return found
end

describe("the language of every screen", function()
    teardown(ui_env.reset)

    for _, lang in ipairs({ "en", "es" }) do
        it("reads as " .. lang .. " from end to end", function()
            local pages = screens.collect(ui_env.for_language(lang))
            assert.is_true(#pages > 100)
            local found = {}
            for _, page in ipairs(pages) do
                for _, line in ipairs(wrong_language(page, lang)) do found[#found + 1] = line end
            end
            assert.are.same({}, found)
        end)
    end

    it("spots Spanish in an English screen and English in a Spanish one", function()
        local function check(text, lang)
            return wrong_language({ name = "x", texts = { text }, keys = { "text" } }, lang)
        end
        assert.are.equal(1, #check("Tienes una mano fuerte", "en"))
        assert.are.equal(1, #check("\194\191Pagar?", "en"))
        assert.are.equal(0, #check("Call the bet with Hugo Pereyra", "en"))
        assert.are.equal(1, #check("Pagar the bet", "es"))
        assert.are.equal(0, #check("Pagar con pot odds", "es"))
    end)
end)
