local cards = require("poker/core/cards")
local i18n = require("poker/i18n/init")
local locale = require("poker/i18n/locale")
local util = require("poker/core/util")

local format = {}

local RANK_LABELS = { "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A" }
local MAX_INITIAL_LETTERS = 6
local SEPARATOR = " · "
local DECIMAL_METRICS = { af = 1 }

format.MISSING = "-"

local language = i18n.GAME_LANGUAGE

function format.set_language(lang)
    language = lang
end

function format.chips(amount)
    return locale.chips(language, amount)
end

function format.money(cents)
    return locale.money(language, cents)
end

function format.signed_money(cents)
    local text = format.money(cents)
    return cents > 0 and "+" .. text or text
end

function format.percent(ratio, decimals)
    if ratio == nil then return format.MISSING end
    return locale.percent(language, ratio, decimals)
end

function format.decimal(value, digits)
    if value == nil then return format.MISSING end
    return locale.decimal(language, value, digits)
end

function format.metric(key, value)
    local digits = DECIMAL_METRICS[key]
    if digits then return format.decimal(value, digits) end
    return format.percent(value)
end

function format.capital(text)
    return (text:gsub("^%l", string.upper))
end

function format.join(...)
    local parts = {}
    for index = 1, select("#", ...) do
        local part = select(index, ...)
        if part then parts[#parts + 1] = part end
    end
    return #parts > 0 and table.concat(parts, SEPARATOR) or nil
end

function format.ordinal(n)
    return locale.ordinal(language, n)
end

function format.blinds(small, big, as_money)
    if not as_money then
        return format.chips(small) .. "/" .. format.chips(big)
    end
    local plain_big = format.money(big):gsub("^%-?" .. locale.currency(language) .. " ", "")
    return format.money(small) .. "/" .. plain_big
end

function format.rank_label(card)
    return RANK_LABELS[cards.rank(card) + 1]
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

-- The roster with the hero's stored name replaced, because the name saved in a roster is in the language of
-- the day it was written.
local function with_hero(roster, hero_seat, hero_name)
    local out = {}
    for index, info in ipairs(roster) do
        out[index] = info.seat == hero_seat and util.merge(info, { name = hero_name }) or info
    end
    return out
end

local function table_names(roster)
    local out = {}
    for short, group in pairs(group_by_short(roster)) do
        if #group == 1 then out[group[1].seat] = short else disambiguate(group, out) end
    end
    return out
end

-- The short name of each seated player, unique at the table, with the hero always shown as hero_name.
-- roster is a list of { seat, name }.
function format.seat_names(roster, hero_seat, hero_name)
    local out = table_names(with_hero(roster, hero_seat, hero_name))
    out[hero_seat] = hero_name
    return out
end

return format
