local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local numbers = require("poker/coach/numbers")
local preflop = require("poker/ai/data/preflop_equity")

local preflop_open = {}

local POSITIONS = { "utg", "mp", "co", "btn", "sb" }
-- Opponents still to act behind each seat at a six-handed table, which indexes preflop_equity.
local BEHIND = { utg = 5, mp = 4, co = 3, btn = 2, sb = 1 }
-- Share of all starting hands that is raised first in from each seat.
local OPEN_SHARE = { utg = 0.13, mp = 0.17, co = 0.25, btn = 0.42, sb = 0.4 }
local BOUNDARY_MARGIN = 0.02
local MAX_ATTEMPTS = 200

local function ranked_classes(behind)
    local order = {}
    for class = 1, combos.CLASS_COUNT do
        order[class] = class
    end
    table.sort(order, function(a, b)
        local equity_a, equity_b = preflop[a][behind], preflop[b][behind]
        if equity_a ~= equity_b then
            return equity_a > equity_b
        end
        return a < b
    end)
    return order
end

-- Fraction of all starting hands that rank at least as high as the class, by equity against
-- as many random hands as there are players left to act.
local function percentile_of(class, behind)
    local cumulative = 0
    for _, ranked in ipairs(ranked_classes(behind)) do
        cumulative = cumulative + #combos.class_combos(ranked) / combos.COUNT
        if ranked == class then
            return cumulative
        end
    end
end

local function hole_text(hole)
    return cards.format(hole[1]) .. " " .. cards.format(hole[2])
end

local function build(hole, position, percentile)
    local class = combos.class_of(hole[1], hole[2])
    return {
        kind = "preflop_open",
        prompt = {
            key = "coach.drill.preflop_open.prompt",
            params = { hand = hole_text(hole), position = position:upper() },
        },
        spot = {
            hole = hole, class = class, position = position, behind = BEHIND[position],
            percentile = percentile, open_share = OPEN_SHARE[position],
        },
        options = {
            { id = "open", label_key = "coach.drill.option.open" },
            { id = "fold", label_key = "coach.drill.option.fold" },
        },
        answer = percentile <= OPEN_SHARE[position] and "open" or "fold",
    }
end

-- Hands within two points of the opening share are skipped, because there the range is a matter
-- of taste and the drill would grade a coin flip.
function preflop_open.generate(rng)
    for _ = 1, MAX_ATTEMPTS do
        local position = POSITIONS[rng:next_int(#POSITIONS)]
        local first, second = combos.cards(rng:next_int(combos.COUNT))
        local percentile = percentile_of(combos.class_of(first, second), BEHIND[position])
        if math.abs(percentile - OPEN_SHARE[position]) >= BOUNDARY_MARGIN then
            return build({ first, second }, position, percentile)
        end
    end
    error("preflop_open: no clear spot found")
end

function preflop_open.explain(drill)
    local spot = drill.spot
    local opens = drill.answer == "open"
    return {
        key = opens and "coach.drill.preflop_open.explain_open" or "coach.drill.preflop_open.explain_fold",
        params = {
            hand = combos.class_name(spot.class),
            position = spot.position:upper(),
            behind = spot.behind,
            equity = numbers.percent(preflop[spot.class][spot.behind]),
            top = numbers.percent(spot.percentile),
            share = numbers.percent(spot.open_share),
        },
    }
end

return preflop_open
