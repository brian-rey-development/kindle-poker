local cards = require("poker/core/cards")

local format = {}

local THOUSANDS_SEPARATOR = "."
local DECIMAL_SEPARATOR = ","
local CURRENCY = "USD"
local CENTS_PER_UNIT = 100
local PERCENT_SCALE = 100
local RANK_LABELS = { "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A" }
local SUIT_LETTERS = { "c", "d", "h", "s" }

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

function format.cards_text(list)
    local parts = {}
    for index, card in ipairs(list) do
        parts[index] = format.card_text(card)
    end
    return table.concat(parts, " ")
end

function format.first_name(name)
    return name:match("^%S+") or name
end

return format
