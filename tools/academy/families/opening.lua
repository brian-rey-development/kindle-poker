-- Raise or fold when nobody has entered yet. The chart is the one the in-game coach uses.
local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local preflop = require("poker/ai/preflop")
local view = require("poker/core/engine/view")
local kit = require("academy/kit")
local table_spot = require("academy/table_spot")

local family = { id = "opening" }

local EARLY, LATE = { "utg", "mp" }, { "co", "btn", "sb" }
local ALL = { "utg", "mp", "co", "btn", "sb" }
local BEHIND = { utg = 5, mp = 4, co = 3, btn = 2, sb = 1 }
local OPEN_SHARE = { utg = 0.13, mp = 0.17, co = 0.25, btn = 0.42, sb = 0.4 }

-- Share of all starting hands at least as strong as this one against the players left to act.
local function percentile_of(class, seat)
    local total = 0
    for _, ranked in ipairs(preflop.ranked_classes(BEHIND[seat])) do
        total = total + #combos.class_combos(ranked) / combos.COUNT
        if ranked == class then return total end
    end
end

local function distance(spot)
    return math.abs(spot.top - OPEN_SHARE[spot.seat])
end

local function swings_with_seat(spot)
    return percentile_of(spot.class, "utg") >= OPEN_SHARE.utg + 0.04
        and percentile_of(spot.class, "btn") <= OPEN_SHARE.btn - 0.04
end

local LEVELS = {
    { seats = ALL, fits = function(spot) return spot.top <= 0.06 or spot.top >= 0.75 end },
    { seats = EARLY, fits = function(spot) return distance(spot) >= 0.07 and spot.top <= 0.45 end },
    { seats = LATE, fits = function(spot) return distance(spot) >= 0.07 and spot.top <= 0.7 end },
    {
        seats = { "utg", "mp", "btn" },
        fits = function(spot) return distance(spot) >= 0.04 and swings_with_seat(spot) end,
    },
    { seats = ALL, fits = function(spot) return distance(spot) >= 0.03 and distance(spot) < 0.07 end },
}

local EXPLAIN = { raise = "ex.opening.explain.raise", fold = "ex.opening.explain.fold" }

local function options_for(answer)
    local options = {
        { id = "raise", label = kit.text("ex.opening.raise") },
        { id = "fold", label = kit.text("ex.opening.fold") },
    }
    options[answer == "raise" and 2 or 1].mistake = "applying"
    return options
end

local function step_of(spot, answer)
    local explain = kit.text(EXPLAIN[answer], {
        hand = combos.class_name(spot.class), seat = view.POSITION_LABELS[spot.seat],
        top = { pct = math.floor(spot.top * 100 + 0.5) / 100 }, share = { pct = OPEN_SHARE[spot.seat] },
    })
    return kit.choice(kit.text("ex.opening.ask"), options_for(answer), answer, explain)
end

function family.build(level, rng, n)
    local rules = LEVELS[level]
    local hole = kit.deal(rng, kit.HOLE_SIZE)
    local class = combos.class_of(hole[1], hole[2])
    local seat = kit.pick(rules.seats, rng)
    local spot = { class = class, seat = seat, top = percentile_of(class, seat) }
    local answer = spot.top <= OPEN_SHARE[seat] and "raise" or "fold"
    if (answer == "raise") ~= kit.rotate(kit.MIXED, n) or not rules.fits(spot) then return nil end
    local at_table = table_spot.new(rng, seat)
    table_spot.until_hero(at_table, false, {})
    return { scene = { hero = cards.text(hole), table = at_table }, steps = { step_of(spot, answer) } }
end

function family.signature(exercise)
    local hole = cards.parse_list(exercise.scene.hero)
    return exercise.scene.table.hero .. combos.class_name(combos.class_of(hole[1], hole[2]))
end

return family
