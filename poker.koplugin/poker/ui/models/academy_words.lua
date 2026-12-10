local cards = require("poker/core/cards")
local format = require("poker/ui/format")
local hand_description = require("poker/core/hand_description")
local scene = require("poker/academy/scene")
local util = require("poker/core/util")

-- Turns the keys and tagged params of an exercise into sentences, and cards into names a beginner can read.
local words = {}

local NAMED_CARDS = 2

local function card_name(t, code)
    local card = assert(cards.parse(code))
    return t("ui.academy.suit." .. cards.format(card):sub(2, 2), { rank = format.rank_label(card) })
end

-- One or two cards are named in full. A longer list gives only the ranks, because the screen marks the cards
-- and a hand spelled out card by card does not fit.
local function card_names(t, text)
    local codes, out = scene.codes(text), {}
    for index, code in ipairs(codes) do
        out[index] = #codes > NAMED_CARDS and format.rank_label(assert(cards.parse(code))) or card_name(t, code)
    end
    return table.concat(out, ", ")
end

local function param(t, value)
    if type(value) ~= "table" then return value end
    if value.hand then
        local hand = assert(cards.parse_list(value.hand))
        return hand_description.render(hand_description.describe(hand), t)
    end
    if value.cards then return card_names(t, value.cards) end
    if value.rank then return t("hand.rank." .. value.rank) end
    return value
end

-- spec is { key, params }.
function words.say(t, spec)
    if not spec then return nil end
    local params = spec.params and util.copy(spec.params)
    for name, value in pairs(params or {}) do params[name] = param(t, value) end
    return t(spec.key, params)
end

function words.family(t, family)
    return t("ui.academy.family." .. family)
end

return words
