local hand_description = require("poker/core/hand_description")
local i18n = require("poker/i18n/init")
local table_layout = require("poker/ui/table_layout")
local numbers = require("poker/coach/numbers")
local page_layout = require("poker/ui/page_layout")
local svg_canvas = require("support/svg_canvas")
local typeset = require("poker/ui/draw/typeset")

local LANGUAGES = { "es", "en" }
local SCREENS = {
    { width = 600, height = 800, dpi = 167 },
    { width = 1072, height = 1448, dpi = 300 },
}
local UNLIMITED = 99
local MAX_CHIPS = 999999
local MAX_RATIO = 0.99
local MAX_BIG_BLINDS = 88.8
local COACH_SIDE_PAD = 4
local RANKS = { "A", "K", "Q", "J", "T", "9", "8", "7", "6", "5", "4", "3", "2" }
local HAND_PARAMS = {
    ["hand.high_card"] = { "high" }, ["hand.pair"] = { "pair" }, ["hand.two_pair"] = { "high", "low" },
    ["hand.trips"] = { "trips" }, ["hand.straight"] = { "high" }, ["hand.flush"] = { "high" },
    ["hand.full_house"] = { "trips", "pair" }, ["hand.quads"] = { "quads" }, ["hand.straight_flush"] = { "high" },
    ["hand.royal_flush"] = {},
}

-- These limits live as locals in the draw and model files: COACH_TEXT_LINES in ui/draw/status.lua, EXPLAIN_LINES
-- in ui/models/hand.lua and ui/models/drill.lua, and PROMPT_LINES in ui/models/drill.lua.
local COACH_BOX = { lines = 2, size = "s", bold = false, kind = "coach" }
local REVIEW_BOX = { lines = 4, size = "m", bold = false, kind = "page" }
local DRILL_PROMPT = { lines = 4, size = "m", bold = true, kind = "page" }
local DRILL_EXPLAIN = { lines = 7, size = "m", bold = false, kind = "page" }
local BUTTON_LABEL = { lines = 1, size = "l", bold = true, kind = "page" }

local function box_of(key)
    if key:find("^coach%.advise%.") then return COACH_BOX end
    if key:find("^coach%.review%.") then return REVIEW_BOX end
    if key:find("^coach%.drill%.[%w_]+%.prompt$") then return DRILL_PROMPT end
    if key:find("^coach%.drill%.[%w_]+%.explain") then return DRILL_EXPLAIN end
    if key:find("^coach%.drill%.") then return BUTTON_LABEL end
    return nil
end

local function glyphs(text)
    return #text:gsub("[\128-\191]", "")
end

local function longest_hand_name(translate)
    local best = ""
    for key, names in pairs(HAND_PARAMS) do
        local pools = { { {} } }
        for _, name in ipairs(names) do
            local next_pool = {}
            for _, params in ipairs(pools[#pools]) do
                for _, rank in ipairs(RANKS) do
                    local copy = { [name] = rank }
                    for k, v in pairs(params) do copy[k] = v end
                    next_pool[#next_pool + 1] = copy
                end
            end
            pools[#pools + 1] = next_pool
        end
        for _, params in ipairs(pools[#pools]) do
            local text = hand_description.render({ key = key, params = params }, translate)
            if glyphs(text) > glyphs(best) then best = text end
        end
    end
    return best
end

local function worst_params(translate)
    local hand = longest_hand_name(translate)
    local chips, ratio = numbers.chips(MAX_CHIPS), numbers.pct(MAX_RATIO)
    return {
        equity = ratio, need = ratio, foldPct = ratio, top = ratio, share = ratio,
        toCall = chips, evCall = chips, evRaise = chips, amount = chips, chosenEv = chips, bestEv = chips,
        loss = chips, pot = chips, bet = chips, total = chips,
        lossBb = numbers.big_blinds(MAX_BIG_BLINDS, 1), value = 99,
        position = "UTG", behind = 5, winner = "A", hand = hand, winnerHand = hand, loserHand = hand,
        handA = "Th Tc", handB = "9d 9s", board = "Th 9c 8d 7s 6h",
    }
end

local function width_and_size(box, screen)
    if box.kind == "coach" then
        local l = table_layout.compute({
            width = screen.width, height = screen.height, dpi = screen.dpi, opponents = 5,
        })
        return l.status.w - 2 * l.px(COACH_SIDE_PAD), l.text[box.size]
    end
    local l = page_layout.compute(screen)
    return l.content_width, l.text[box.size]
end

local function coach_keys(strings)
    local keys = {}
    for key in pairs(strings) do
        if key:find("^coach%.advise%.") or key:find("^coach%.review%.") or key:find("^coach%.drill%.") then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    return keys
end

describe("coach copy fits its box", function()
    for _, lang in ipairs(LANGUAGES) do
        local strings = require("poker/i18n/" .. lang .. "/coach")
        local translate = i18n.new(lang)
        local params = worst_params(translate)

        it("has a box for every coach.advise, coach.review and coach.drill key in " .. lang, function()
            for _, key in ipairs(coach_keys(strings)) do
                assert.is_table(box_of(key), key .. " has no box in this spec")
            end
        end)

        for _, screen in ipairs(SCREENS) do
            it("wraps every coach string inside its lines in " .. lang .. " at " .. screen.width, function()
                local canvas = svg_canvas.new(screen.width, screen.height)
                local over = {}
                for _, key in ipairs(coach_keys(strings)) do
                    local box = box_of(key)
                    local text = translate(key, params)
                    assert.is_nil(text:find("{", 1, true), key .. " keeps a placeholder: " .. text)
                    local width, size = width_and_size(box, screen)
                    local lines = typeset.wrap(canvas, text, size, box.bold, width, UNLIMITED)
                    if #lines > box.lines then
                        over[#over + 1] = string.format("%s: %d lines, limit %d, %d glyphs", key, #lines, box.lines,
                            glyphs(text))
                    end
                end
                assert.are.same({}, over)
            end)
        end
    end
end)
