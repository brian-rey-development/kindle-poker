local ui_env = require("support/ui_env")

local PLUGIN = "poker.koplugin/poker/"
local PREFIXES = require("support/scan").prefixes()

local function strings_files(lang)
    local files = {}
    for index, prefix in ipairs(PREFIXES) do files[index] = "i18n/" .. lang .. "/" .. prefix end
    return files
end

local FILES = { en = strings_files("en"), es = strings_files("es") }
for _, data_file in ipairs({ "ai/data/characters_en", "career/data/venues_en" }) do
    table.insert(FILES.en, data_file)
end
for _, data_file in ipairs({ "ai/data/characters_es", "career/data/venues_es" }) do
    table.insert(FILES.es, data_file)
end
local EXCLAMATIONS = { "!", "\194\161" }
-- A banned entry matches at the start of a word. whole also needs the word to end there.
local BANNED = {
    en = {
        { "journey" }, { "unlock" }, { "master" }, { "elevate" }, { "thrill" }, { "exciting" }, { "seamless" },
        { "legendary" }, { "iconic" }, { "nestled" }, { "vibrant" }, { "bustling" }, { "embark" }, { "delve" },
        { "ultimate" }, { "testament" }, { "tapestry" }, { "level up" }, { "dive into" }, { "dive in", true },
    },
    es = {
        { "aventura \195\169pica" }, { "desbloque" }, { "domina", true }, { "domin\195\161", true },
        { "dominar", true }, { "emocionante" }, { "legendari" }, { "ic\195\179nico" }, { "incre\195\173ble" },
        { "experiencia \195\186nica" }, { "s\195\186merge" }, { "sumergite" },
        -- Regional forms. The game speaks a neutral Spanish.
        { "vos", true }, { "ac\195\161", true }, { "ten\195\169s", true }, { "pod\195\169s", true },
        { "necesit\195\161s", true }, { "gan\195\161s", true },
    },
}
-- "Not X, but Y" and its Spanish form, which read as a stock line.
local CONTRASTS = {
    en = {
        "not [^.!?]-, but ", "not just ", "not only ", "n't [^.!?]-, it's ", "not [^.!?]-; it's ", "rather than just ",
    },
    es = { "%f[%a]no [^.!?]-, sino ", "%f[%a]no [^.!?]- sino ", "no solo ", "no s\195\179lo ", "no solamente " },
}

local function is_letter(char)
    return char ~= "" and (char:match("%a") ~= nil or char:byte() >= 128)
end

local function found_word(text, term, whole)
    local from = 1
    while true do
        local first, last = text:find(term, from, true)
        if not first then return false end
        local starts = not is_letter(text:sub(first - 1, first - 1))
        local ends = not whole or not is_letter(text:sub(last + 1, last + 1))
        if starts and ends then return true end
        from = first + 1
    end
end

local function problems_in(text, lang)
    local lowered, out = text:lower(), {}
    for _, banned in ipairs(BANNED[lang]) do
        if found_word(lowered, banned[1], banned[2]) then out[#out + 1] = "has the word " .. banned[1] end
    end
    for _, mark in ipairs(EXCLAMATIONS) do
        if text:find(mark, 1, true) then out[#out + 1] = "has an exclamation mark" end
    end
    for _, pattern in ipairs(CONTRASTS[lang]) do
        if lowered:find(pattern) then out[#out + 1] = "has a not X but Y contrast" end
    end
    return out
end

local function copy_problems(lang)
    local found = {}
    for _, file in ipairs(FILES[lang]) do
        for _, text in ipairs(ui_env.flatten(dofile(PLUGIN .. file .. ".lua")).texts) do
            for _, problem in ipairs(problems_in(text, lang)) do
                found[#found + 1] = file .. ": " .. text:sub(1, 60) .. " " .. problem
            end
        end
    end
    return found
end

describe("the voice of the copy", function()
    for _, lang in ipairs({ "en", "es" }) do
        it("has no hype words, exclamations or stock contrasts in " .. lang, function()
            assert.are.same({}, copy_problems(lang))
        end)
    end

    it("catches the words and constructions it bans", function()
        local function flagged(text, lang) return #problems_in(text, lang) > 0 end
        assert.is_true(flagged("Begin your journey", "en"))
        assert.is_true(flagged("Unlocked", "en"))
        assert.is_false(flagged("A casino with a dive bar", "en"))
        assert.is_true(flagged("It is not luck, but patience.", "en"))
        assert.is_true(flagged("Well done!", "en"))
        assert.is_true(flagged("Domin\195\161 el juego", "es"))
        assert.is_false(flagged("El domin\195\179 del domingo", "es"))
        assert.is_true(flagged("No es suerte, sino paciencia.", "es"))
        assert.is_false(flagged("Un casino en la costa", "es"))
    end)
end)
