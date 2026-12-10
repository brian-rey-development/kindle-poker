local characters = require("poker/ai/data/characters")
local characters_en = require("poker/ai/data/characters_en")
local characters_es = require("poker/ai/data/characters_es")
local venues = require("poker/career/data/venues")
local venues_en = require("poker/career/data/venues_en")
local venues_es = require("poker/career/data/venues_es")
local scan = require("support/scan")

local MAX_BIO_CHARS = 320
local EM_DASH = "\226\128\148"
local BANNED_WORDS = { "rock", "tag", "lag", "station", "maniac", "nit", "fish", "whale" }
local KEEP_ACCENTS = {
    "Neuquén", "Córdoba", "Valparaíso", "Medellín", "Bogotá", "Concepción", "Viña del Mar", "São Paulo",
    "Gualeguaychú", "San Sebastián",
}
local NON_ASCII = "[\128-\255]"

local function utf8_length(text)
    return #text:gsub("[\128-\191]", "")
end

local function has_word(text, word)
    return text:lower():find("%f[%w]" .. scan.escaped(word) .. "%f[^%w]") ~= nil
end

local function without_proper_nouns(text)
    return scan.without(text, KEEP_ACCENTS, "")
end

local function all_texts()
    local texts = {}
    for id, entry in pairs(characters_en) do
        texts[#texts + 1] = { id = id, text = entry.origin }
        texts[#texts + 1] = { id = id, text = entry.bio }
    end
    for id, entry in pairs(venues_en) do
        texts[#texts + 1] = { id = id, text = entry.name }
        texts[#texts + 1] = { id = id, text = entry.intro }
    end
    return texts
end

describe("character texts", function()
    for lang, texts in pairs({ es = characters_es, en = characters_en }) do
        it("covers every character id with an origin and a short bio in " .. lang, function()
            for _, c in ipairs(characters) do
                local entry = texts[c.id]
                assert.is_table(entry, c.id)
                assert.is_true(type(entry.origin) == "string" and entry.origin ~= "", c.id .. " origin")
                assert.is_true(type(entry.bio) == "string" and entry.bio ~= "", c.id .. " bio")
                assert.is_true(utf8_length(entry.bio) <= MAX_BIO_CHARS, c.id .. " bio too long")
            end
        end)

        it("has no extra ids and no extra fields in " .. lang, function()
            local known = {}
            for _, c in ipairs(characters) do known[c.id] = true end
            for id, entry in pairs(texts) do
                assert.is_true(known[id] == true, id .. " is not a character")
                for field in pairs(entry) do
                    assert.is_true(field == "origin" or field == "bio", id .. " has field " .. field)
                end
            end
        end)
    end

    it("keeps text out of the character data", function()
        for _, c in ipairs(characters) do
            assert.is_nil(c.origin, c.id)
            assert.is_nil(c.bio, c.id)
        end
    end)
end)

describe("venue texts", function()
    for lang, texts in pairs({ es = venues_es, en = venues_en }) do
        it("covers every venue id with a name and an intro in " .. lang, function()
            for _, v in ipairs(venues) do
                local entry = texts[v.id]
                assert.is_table(entry, v.id)
                assert.is_true(type(entry.name) == "string" and entry.name ~= "", v.id .. " name")
                assert.is_true(type(entry.intro) == "string" and entry.intro ~= "", v.id .. " intro")
            end
        end)

        it("has no extra ids and no extra fields in " .. lang, function()
            local known = {}
            for _, v in ipairs(venues) do known[v.id] = true end
            for id, entry in pairs(texts) do
                assert.is_true(known[id] == true, id .. " is not a venue")
                for field in pairs(entry) do
                    assert.is_true(field == "name" or field == "intro", id .. " has field " .. field)
                end
            end
        end)
    end

    it("keeps text out of the venue numbers", function()
        for _, v in ipairs(venues) do
            assert.is_nil(v.name, v.id)
            assert.is_nil(v.intro, v.id)
        end
    end)
end)

describe("english text rules", function()
    it("keeps accented letters only inside whitelisted proper nouns", function()
        for _, item in ipairs(all_texts()) do
            local rest = without_proper_nouns(item.text)
            assert.is_nil(rest:find(NON_ASCII), item.id .. " has non-ASCII text " .. item.text)
        end
    end)

    it("never names a play style", function()
        for _, item in ipairs(all_texts()) do
            for _, word in ipairs(BANNED_WORDS) do
                local text = scan.without(item.text:lower(), scan.BUSINESS_PHRASES, " ")
                assert.is_false(has_word(text, word), item.id .. " contains " .. word)
            end
        end
    end)

    it("uses no em dash, exclamation mark or colon", function()
        for _, item in ipairs(all_texts()) do
            assert.is_nil(item.text:find(EM_DASH, 1, true), item.id .. " has an em dash")
            assert.is_nil(item.text:find("!", 1, true), item.id .. " has an exclamation mark")
            assert.is_nil(item.text:find(": ", 1, true), item.id .. " has a colon")
        end
    end)
end)
