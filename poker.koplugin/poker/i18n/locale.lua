local locale = {}

local DEFAULT_LANGUAGE = "es"
local PERCENT_SCALE = 100
local CENTS_PER_UNIT = 100
local ONE_DECIMAL = 1
local CURRENCY = "USD"
local CENTURY = 100
local TEEN_FIRST, TEEN_LAST = 11, 13
local DECADE = 10
local EN_SUFFIXES = { [1] = "st", [2] = "nd", [3] = "rd" }
local EN_DEFAULT_SUFFIX = "th"
-- sign, currency, whole units, decimal separator, cents.
local MONEY_LAYOUT = "%s%s %s%s%02d"
local PERCENT_LAYOUT = "%s%%"

local function es_suffix()
    return ""
end

local function en_suffix(n)
    local last_two = n % CENTURY
    local teen = last_two >= TEEN_FIRST and last_two <= TEEN_LAST
    return not teen and EN_SUFFIXES[n % DECADE] or EN_DEFAULT_SUFFIX
end

local LOCALES = {
    es = {
        thousands = ".", decimal = ",", currency = CURRENCY, money = MONEY_LAYOUT, percent = PERCENT_LAYOUT,
        ordinal_suffix = es_suffix,
    },
    en = {
        thousands = ",", decimal = ".", currency = CURRENCY, money = MONEY_LAYOUT, percent = PERCENT_LAYOUT,
        ordinal_suffix = en_suffix,
    },
}

function locale.get(lang)
    return LOCALES[lang] or LOCALES[DEFAULT_LANGUAGE]
end

local function round_half_up(value)
    return math.floor(value + 0.5)
end

local function sign_of(value)
    return value < 0 and "-" or ""
end

local function group_thousands(digits, separator)
    local out = digits
    local count
    repeat
        out, count = out:gsub("^(%d+)(%d%d%d)", function(head, tail) return head .. separator .. tail end)
    until count == 0
    return out
end

local function whole_digits(count)
    return string.format("%.0f", count)
end

function locale.chips(lang, amount)
    local rounded = round_half_up(amount)
    return sign_of(rounded) .. group_thousands(whole_digits(math.abs(rounded)), locale.get(lang).thousands)
end

function locale.decimal(lang, value, digits)
    local separator = locale.get(lang).decimal
    local text = string.format("%." .. digits .. "f", value):gsub("^%-(0%.?0*)$", "%1")
    return (text:gsub("%.", function() return separator end))
end

function locale.currency(lang)
    return locale.get(lang).currency
end

function locale.money(lang, cents)
    local rules = locale.get(lang)
    local rounded = round_half_up(cents)
    local absolute = math.abs(rounded)
    local units = math.floor(absolute / CENTS_PER_UNIT)
    return string.format(
        rules.money, sign_of(rounded), rules.currency, group_thousands(whole_digits(units), rules.thousands),
        rules.decimal, absolute % CENTS_PER_UNIT
    )
end

local function percent_number(lang, ratio, digits)
    if not digits or digits <= 0 then
        return tostring(round_half_up(ratio * PERCENT_SCALE))
    end
    return locale.decimal(lang, ratio * PERCENT_SCALE, digits)
end

function locale.percent(lang, ratio, digits)
    return string.format(locale.get(lang).percent, percent_number(lang, ratio, digits))
end

function locale.ordinal(lang, n)
    return locale.chips(lang, n) .. locale.get(lang).ordinal_suffix(n)
end

-- The tags a producer that cannot require this module leaves in message params. Each renders as the bare
-- number, because the message text keeps its own "%" and unit words.
local TAGS = {
    chips = function(lang, value) return locale.chips(lang, value.chips) end,
    pct = function(lang, value) return percent_number(lang, value.pct, value.digits) end,
    dec = function(lang, value) return locale.decimal(lang, value.dec, value.digits or ONE_DECIMAL) end,
    ord = function(lang, value) return locale.ordinal(lang, value.ord) end,
    bb = function(lang, value) return locale.decimal(lang, value.bb, ONE_DECIMAL) end,
}

function locale.tagged(lang, value)
    for tag, render in pairs(TAGS) do
        if type(value[tag]) == "number" then return render(lang, value) end
    end
    return nil
end

return locale
