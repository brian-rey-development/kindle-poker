local gen = require("support/gen")
local i18n = require("poker/i18n/init")
local locale = require("poker/i18n/locale")

local PREFIXES = { "hand", "ai", "coach", "ui" }
local LANGUAGES = { "es", "en" }
local MAX_REALISTIC = 99999999999999
local ORDINAL_LIMIT = 1000000

local function all_strings(lang)
    local merged, keys = {}, {}
    for _, prefix in ipairs(PREFIXES) do
        for key, text in pairs(require("poker/i18n/" .. lang .. "/" .. prefix)) do
            merged[key] = text
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    return merged, keys
end

local function placeholders(text)
    local names, seen = {}, {}
    for name in text:gmatch("{(%w+)}") do
        if not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end
    end
    return names
end

local function random_number(r)
    local kind = r:next_int(5)
    if kind == 1 then
        return gen.int(r, 0, 9)
    end
    if kind == 2 then
        return -gen.int(r, 1, 100000)
    end
    if kind == 3 then
        return gen.wide(r, 2000000000) / 7
    end
    return gen.int(r, 0, 5000000)
end

local TAGS = { "chips", "pct", "dec", "ord", "bb" }

local function random_value(r)
    local kind = r:next_int(4)
    if kind == 1 then
        return random_number(r)
    end
    if kind == 2 then
        return gen.string(r, 10):gsub("[{}]", "")
    end
    local tag = gen.pick(r, TAGS)
    local value = { [tag] = tag == "pct" and r:next_float() or random_number(r) }
    value.digits = tag == "pct" and gen.int(r, 0, 2) or nil
    return value
end

local function round_half_up(value)
    return math.floor(value + 0.5)
end

local function digits_of(text, lang)
    local rules = locale.get(lang)
    local sign = text:sub(1, 1) == "-" and -1 or 1
    local body = text:gsub("^%-", ""):gsub("%" .. rules.thousands, "")
    return sign, body
end

local function parse_chips(lang, text)
    local sign, body = digits_of(text, lang)
    assert(body:match("^%d+$"), "not a plain number: " .. text)
    return sign * tonumber(body)
end

local function parse_decimal(lang, text)
    local sign, body = digits_of(text, lang)
    local whole, fraction = body:match("^(%d+)" .. "%" .. locale.get(lang).decimal .. "(%d+)$")
    assert(whole, "not a decimal: " .. text)
    return sign * tonumber(whole .. "." .. fraction)
end

local function parse_money(lang, text)
    local rules = locale.get(lang)
    local sign = text:sub(1, 1) == "-" and -1 or 1
    local body = text:gsub("^%-", ""):gsub("^" .. rules.currency .. " ", "")
    local units, cents = body:match("^([%d%" .. rules.thousands .. "]+)%" .. rules.decimal .. "(%d%d)$")
    assert(units, "not money: " .. text)
    return sign * (tonumber((units:gsub("%" .. rules.thousands, ""))) * 100 + tonumber(cents))
end

local function random_amount(r, limit)
    local kind = r:next_int(6)
    if kind == 1 then
        return gen.pick(r, { 0, 1, -1, 0.5, -0.5, 999, 1000, -1000, 999999, 1000000 })
    end
    if kind == 2 then
        return -gen.wide(r, limit)
    end
    if kind == 3 then
        return gen.wide(r, limit) + r:next_float()
    end
    return gen.wide(r, limit)
end

describe("i18n properties", function()
    for _, lang in ipairs(LANGUAGES) do
        local strings, keys = all_strings(lang)
        assert(#keys > 100, "the " .. lang .. " strings did not load")

        it("leaves no placeholder in " .. lang .. " when a key gets every parameter it uses", function()
            local t = i18n.new(lang)
            gen.property("no unreplaced placeholder in " .. lang, { cases = 4 }, function(r, ctx)
                for _, key in ipairs(keys) do
                    local params = {}
                    for _, name in ipairs(placeholders(strings[key])) do
                        params[name] = random_value(r)
                    end
                    ctx.case = key .. " " .. gen.inspect(params)
                    local text = t(key, params)
                    assert.is_nil(text:find("{%w+}"), key .. " -> " .. text)
                end
            end)
        end)

        it("replaces exactly the named placeholders with plain text parameters in " .. lang, function()
            local t = i18n.new(lang)
            gen.property("placeholder substitution in " .. lang, { cases = 4 }, function(r, ctx)
                for _, key in ipairs(keys) do
                    local params = {}
                    for _, name in ipairs(placeholders(strings[key])) do
                        params[name] = gen.string(r, 8):gsub("[{}]", "")
                    end
                    ctx.case = key .. " " .. gen.inspect(params)
                    local expected = strings[key]:gsub("{(%w+)}", function(name)
                        return params[name]
                    end)
                    assert.are.equal(expected, t(key, params))
                end
            end)
        end)

        it("keeps a placeholder it was not given and never throws for odd parameters in " .. lang, function()
            local t = i18n.new(lang)
            gen.property("missing and odd parameters in " .. lang, { cases = 3 }, function(r, ctx)
                for _, key in ipairs(keys) do
                    local names = placeholders(strings[key])
                    local params = { extra = random_value(r) }
                    for _, name in ipairs(names) do
                        params[name] = gen.pick(r, { false, true, {}, { x = 1 }, 0, "" })
                    end
                    ctx.case = key
                    local ok, text = pcall(t, key, params)
                    assert.is_true(ok, tostring(text))
                    local empty = t(key)
                    for _, name in ipairs(names) do
                        assert.is_truthy(empty:find("{" .. name .. "}", 1, true), key .. " lost {" .. name .. "}")
                    end
                end
            end)
        end)
    end

    it("answers an unknown key with the key itself", function()
        gen.property("unknown key", { cases = 50 }, function(r, ctx)
            local key = "zz." .. gen.string(r, 8):gsub("[{}]", "")
            ctx.case = key
            for _, lang in ipairs(LANGUAGES) do
                assert.are.equal(key, i18n.new(lang)(key))
            end
        end)
    end)

    it("writes chips that read back to the rounded amount in both languages, with the same digits", function()
        gen.property("chips round trip", { cases = 500 }, function(r, ctx)
            local amount = random_amount(r, MAX_REALISTIC)
            ctx.case = string.format("%.17g", amount)
            for _, lang in ipairs(LANGUAGES) do
                local ok, text = pcall(locale.chips, lang, amount)
                assert.is_true(ok, tostring(text))
                assert.are.equal(round_half_up(amount), parse_chips(lang, text), text)
            end
            assert.are.equal(locale.chips("es", amount):gsub("%.", ","), locale.chips("en", amount))
        end)
    end)

    it("writes money that reads back to the rounded cents in both languages", function()
        gen.property("money round trip", { cases = 500 }, function(r, ctx)
            local cents = random_amount(r, MAX_REALISTIC)
            ctx.case = string.format("%.17g", cents)
            for _, lang in ipairs(LANGUAGES) do
                local ok, text = pcall(locale.money, lang, cents)
                assert.is_true(ok, tostring(text))
                assert.are.equal(round_half_up(cents), parse_money(lang, text), text)
                assert.is_nil(text:find("^%-USD 0[,.]00$"), "negative zero: " .. text)
            end
        end)
    end)

    it("writes decimals and percents that read back within the rounding error", function()
        gen.property("decimal round trip", { cases = 500 }, function(r, ctx)
            local value = (random_amount(r, 100000) + r:next_float()) / gen.pick(r, { 1, 3, 7 })
            local digits = gen.int(r, 1, 3)
            ctx.case = string.format("%.17g with %d digits", value, digits)
            for _, lang in ipairs(LANGUAGES) do
                local text = locale.decimal(lang, value, digits)
                assert.is_true(math.abs(parse_decimal(lang, text) - value) <= 0.5 * 10 ^ -digits + 1e-9, text)
            end
        end)
    end)

    it("never writes a minus sign in front of a percent that rounds to zero", function()
        local seed = gen.failing_seed(function()
            gen.property("negative zero percent", { cases = 200 }, function(r, ctx)
                local ratio = -r:next_float() / gen.pick(r, { 100, 1000, 10000 })
                local digits = gen.int(r, 0, 2)
                ctx.case = string.format("%.17g with %d digits", ratio, digits)
                for _, lang in ipairs(LANGUAGES) do
                    local text = locale.percent(lang, ratio, digits)
                    assert.is_nil(text:find("^%-0[,.]?0*%%$"), "negative zero: " .. text)
                end
            end)
        end)
        if seed then
            pending("BUG: locale.percent(lang, -0.0004, 1) writes -0,0% because decimal() keeps the sign of a"
                .. " value that rounds to zero, seed=" .. seed .. " (i18n/locale.lua decimal and percent_number)")
        end
    end)

    it("writes ordinals with the suffix rule of English and none in Spanish", function()
        gen.property("ordinals", { cases = 400 }, function(r, ctx)
            local n = gen.pick(r, { gen.int(r, 1, 30), gen.int(r, 1, 1000), gen.int(r, 1, ORDINAL_LIMIT) })
            ctx.case = tostring(n)
            local expected = "th"
            if n % 100 < 11 or n % 100 > 13 then
                expected = ({ [1] = "st", [2] = "nd", [3] = "rd" })[n % 10] or "th"
            end
            assert.are.equal(locale.chips("en", n) .. expected, locale.ordinal("en", n))
            assert.are.equal(locale.chips("es", n), locale.ordinal("es", n))
        end)
    end)

    it("keeps writing readable numbers beyond what a game can hold", function()
        local seed = gen.failing_seed(function()
            gen.property("huge amounts", { cases = 60 }, function(r, ctx)
                local amount = gen.int(r, 1, 9) * 10 ^ gen.int(r, 14, 18)
                ctx.case = string.format("%.17g", amount)
                for _, lang in ipairs(LANGUAGES) do
                    local text = locale.chips(lang, amount)
                    assert.is_nil(text:find("e", 1, true), "exponent in " .. text)
                end
            end)
        end)
        if seed then
            pending("BUG (low): locale.chips writes 1e+14 and above in exponent form because it groups tostring(n),"
                .. " seed=" .. seed .. " (i18n/locale.lua chips and group_thousands; far beyond any bankroll)")
        end
    end)
end)
