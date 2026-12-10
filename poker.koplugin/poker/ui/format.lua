local cards = require("poker/core/cards")

local format = {}

local THOUSANDS_SEPARATOR = "."
local DECIMAL_SEPARATOR = ","
local CURRENCY = "USD"
local CENTS_PER_UNIT = 100
local PERCENT_SCALE = 100
local RANK_LABELS = { "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A" }
local SUIT_LETTERS = { "c", "d", "h", "s" }
local MAX_INITIAL_LETTERS = 6

local function group_thousands(digits)
    local out = digits
    local count
    repeat
        out, count = out:gsub("^(%d+)(%d%d%d)", "%1" .. THOUSANDS_SEPARATOR .. "%2")
    until count == 0
    return out
end

local function round_half_up(value)
    return math.floor(value + 0.5)
end

local function sign_of(value)
    return value < 0 and "-" or ""
end

function format.chips(amount)
    local rounded = round_half_up(amount)
    return sign_of(rounded) .. group_thousands(tostring(math.abs(rounded)))
end

function format.money(cents)
    local rounded = round_half_up(cents)
    local absolute = math.abs(rounded)
    local units = math.floor(absolute / CENTS_PER_UNIT)
    local remainder = absolute % CENTS_PER_UNIT
    return string.format(
        "%s%s %s%s%02d",
        sign_of(rounded), CURRENCY, group_thousands(tostring(units)), DECIMAL_SEPARATOR, remainder
    )
end

function format.percent(ratio, decimals)
    if not decimals or decimals <= 0 then
        return string.format("%d%%", round_half_up(ratio * PERCENT_SCALE))
    end
    local text = string.format("%." .. decimals .. "f", ratio * PERCENT_SCALE)
    return (text:gsub("%.", DECIMAL_SEPARATOR)) .. "%"
end

function format.blinds(small, big, as_money)
    if not as_money then
        return format.chips(small) .. "/" .. format.chips(big)
    end
    local plain_big = format.money(big):gsub("^%-?" .. CURRENCY .. " ", "")
    return format.money(small) .. "/" .. plain_big
end

function format.rank_label(card)
    return RANK_LABELS[cards.rank(card) + 1]
end

function format.suit_letter(card)
    return SUIT_LETTERS[cards.suit(card) + 1]
end

function format.card_text(card)
    return format.rank_label(card) .. format.suit_letter(card)
end

local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local SURNAME_FIRST = { Jung = true, Seo = true, Cheng = true, Chua = true }

local function given_and_family(name)
    local given, family = name:match("^(%S+)%s+(.+)$")
    return given or name, family
end

local function with_initials(name, length)
    local given, family = given_and_family(name)
    if SURNAME_FIRST[given] or not family then return name end
    local prefix = family:match("^" .. string.rep(UTF8_CHAR, length))
    if not prefix or prefix == family then return name end
    return given .. " " .. prefix .. "."
end

function format.first_name(name)
    local given = given_and_family(name)
    return SURNAME_FIRST[given] and name or given
end

local function group_by_short(roster)
    local groups = {}
    for _, info in ipairs(roster) do
        local short = format.first_name(info.name)
        groups[short] = groups[short] or {}
        table.insert(groups[short], info)
    end
    return groups
end

local function distinct(labels)
    local seen = {}
    for _, label in ipairs(labels) do
        if seen[label] then return false end
        seen[label] = true
    end
    return true
end

local function disambiguate(group, out)
    local labels = {}
    for length = 1, MAX_INITIAL_LETTERS do
        labels = {}
        for index, info in ipairs(group) do labels[index] = with_initials(info.name, length) end
        if distinct(labels) then break end
    end
    for index, info in ipairs(group) do out[info.seat] = labels[index] end
end

-- The short name of each seated player, unique at the table. roster is a list of { seat, name }.
function format.table_names(roster)
    local out = {}
    for short, group in pairs(group_by_short(roster)) do
        if #group == 1 then out[group[1].seat] = short else disambiguate(group, out) end
    end
    return out
end

return format
