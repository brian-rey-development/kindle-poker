local PREFIXES = require("poker/i18n/init").PREFIXES
local LANGUAGES = { "es", "en" }
local EM_DASH = "\226\128\148"
local FORBIDDEN = { { "!", "exclamation mark" }, { ": ", "colon in prose" }, { EM_DASH, "em dash" } }
local SPANISH_ONLY = {
    "\195\161", "\195\169", "\195\173", "\195\179", "\195\186", "\195\177", "\195\188",
    "\195\129", "\195\137", "\195\141", "\195\147", "\195\154", "\195\145", "\195\156",
    "\194\191", "\194\161",
}
local PLURAL_SUFFIXES = { ".one", ".other" }
-- A language is listed by its own name, so a player stuck in the wrong one can still find theirs.
local NATIVE_NAMES = { ["ui.settings.language"] = true, ["ui.settings.language_es"] = true }

local function strings_of(lang, prefix)
    return require("poker/i18n/" .. lang .. "/" .. prefix)
end

local function sorted_keys(strings)
    local keys = {}
    for key in pairs(strings) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function placeholders(text)
    local names = {}
    for name in text:gmatch("{(%w+)}") do
        names[name] = true
    end
    return table.concat(sorted_keys(names), ",")
end

local function missing_from(source, target)
    local missing = {}
    for _, key in ipairs(sorted_keys(source)) do
        if target[key] == nil then
            missing[#missing + 1] = key
        end
    end
    return missing
end

local function plural_base(key)
    for _, suffix in ipairs(PLURAL_SUFFIXES) do
        if key:sub(-#suffix) == suffix then
            return key:sub(1, -#suffix - 1), suffix
        end
    end
end

for _, prefix in ipairs(PREFIXES) do
    describe("i18n parity for " .. prefix, function()
        local es, en = strings_of("es", prefix), strings_of("en", prefix)

        it("has the same keys in Spanish and English", function()
            assert.are.same({}, missing_from(es, en), "keys missing in en")
            assert.are.same({}, missing_from(en, es), "keys missing in es")
        end)

        it("uses the same placeholders in every key", function()
            for key, text in pairs(es) do
                assert.are.equal(placeholders(text), placeholders(en[key] or ""), key)
            end
        end)

        for _, lang in ipairs(LANGUAGES) do
            local strings = strings_of(lang, prefix)

            it("keeps the " .. lang .. " keys under the " .. prefix .. " prefix", function()
                for key in pairs(strings) do
                    assert.are.equal(prefix .. ".", key:sub(1, #prefix + 1), key)
                end
            end)

            it("pairs .one with .other in " .. lang, function()
                for key in pairs(strings) do
                    local base, suffix = plural_base(key)
                    if base then
                        local twin = base .. (suffix == ".one" and ".other" or ".one")
                        assert.is_string(strings[twin], key .. " needs " .. twin)
                    end
                end
            end)

            it("follows the copy rules in " .. lang, function()
                for key, text in pairs(strings) do
                    assert.is_string(text, key)
                    for _, rule in ipairs(FORBIDDEN) do
                        assert.is_nil(text:find(rule[1], 1, true), key .. " has " .. rule[2])
                    end
                end
            end)
        end

        it("has no Spanish characters in English", function()
            for key, text in pairs(en) do
                for _, mark in ipairs(NATIVE_NAMES[key] and {} or SPANISH_ONLY) do
                    assert.is_nil(text:find(mark, 1, true), key .. " has a Spanish character")
                end
            end
        end)
    end)
end
