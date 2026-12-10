local view = require("poker/core/engine/view")
local kit = require("academy/kit")
local table_spot = require("academy/table_spot")

local family = { id = "stacks" }

local DEPTHS = { 8, 10, 12, 15, 18, 20, 25, 30, 35, 40, 50, 60, 75, 80, 90, 120, 150, 200 }
local OPENS = { 2.5, 3, 4, 5 }
local CALLER_SEATS = { "mp", "co" }
local LATE_SEATS = { "btn", "sb", "bb" }
local OPTION_COUNT = 4

-- Keeps the right value and the first three wrong ones that read differently.
local function number_options(rng, key, right, slips)
    local seen, wrongs = { [right] = true }, {}
    for _, slip in ipairs(slips) do
        local value = slip[1]
        if #wrongs < OPTION_COUNT - 1 and value > 0 and value % 1 == 0 and not seen[value] then
            seen[value] = true
            wrongs[#wrongs + 1] = { label = kit.text(key, { amount = { chips = value } }), mistake = slip[2] }
        end
    end
    if #wrongs < OPTION_COUNT - 1 then return nil end
    return kit.options(rng, { label = kit.text(key, { amount = { chips = right } }) }, wrongs)
end

local function built(spot, ask, options, answer, explain)
    return { scene = { table = spot }, steps = { kit.choice(ask, options, answer, explain) } }
end

local function other_seat(rng, hero)
    local seat = kit.pick(table_spot.PREFLOP_ORDER, rng)
    if seat == hero then return nil end
    return seat
end

local function own_depth(rng)
    local spot = table_spot.new(rng, kit.pick(table_spot.PREFLOP_ORDER, rng))
    local small, big = spot.blinds[1], spot.blinds[2]
    local depth = kit.pick(DEPTHS, rng)
    local stack = depth * big
    spot.stacks = { [spot.hero] = stack }
    local slips = { { stack / small, "concept" }, { depth * 10, "math" }, { depth / 2, "math" },
        { depth + 10, "math" } }
    local options, answer = number_options(rng, "ex.stacks.blinds", depth, slips)
    if not options then return nil end
    local params = { stack = { chips = stack }, blind = { chips = big }, count = depth }
    local explain = kit.text("ex.stacks.depth.explain", params)
    return built(spot, kit.text("ex.stacks.depth.ask"), options, answer, explain)
end

-- Two players with different stacks. The hero is the shorter one when short is true.
local function two_stacks(rng, short)
    local spot = table_spot.new(rng, kit.pick(table_spot.PREFLOP_ORDER, rng))
    local rival = other_seat(rng, spot.hero)
    local first, second = kit.pick(DEPTHS, rng), kit.pick(DEPTHS, rng)
    if not rival or first == second then return nil end
    local small, large = math.min(first, second), math.max(first, second)
    local big = spot.blinds[2]
    spot.stacks = { [spot.hero] = (short and small or large) * big, [rival] = (short and large or small) * big }
    return spot, rival, small, large
end

local function effective_chips(rng, n)
    local spot, rival, small, large = two_stacks(rng, kit.rotate(kit.MIXED, n))
    if not spot then return nil end
    local big = spot.blinds[2]
    local low, high = small * big, large * big
    local slips = { { high, "concept" }, { low + high, "concept" }, { high - low, "math" }, { low / 2, "math" } }
    local options, answer = number_options(rng, "ex.rules.chips", low, slips)
    if not options then return nil end
    local seat = view.POSITION_LABELS[rival]
    local ask = kit.text("ex.stacks.effective.ask", { seat = seat })
    local explain = kit.text("ex.stacks.effective.explain", { amount = { chips = low }, other = { chips = high } })
    return built(spot, ask, options, answer, explain)
end

local function effective_blinds(rng, n)
    local spot, rival, small, large = two_stacks(rng, kit.rotate(kit.MIXED, n))
    if not spot then return nil end
    local big = spot.blinds[2]
    local ratio = big / spot.blinds[1]
    local slips = { { large, "concept" }, { small * ratio, "concept" }, { small + large, "concept" },
        { large - small, "math" }, { small * 10, "math" } }
    local options, answer = number_options(rng, "ex.stacks.blinds", small, slips)
    if not options then return nil end
    local ask = kit.text("ex.stacks.effectiveBlinds.ask", { seat = view.POSITION_LABELS[rival] })
    local params = { amount = { chips = small * big }, blind = { chips = big }, count = small }
    return built(spot, ask, options, answer, kit.text("ex.stacks.effectiveBlinds.explain", params))
end

-- An early raise, some calls, and the hero still to act from a late seat.
local function raised_pot(rng, hero_seats)
    local spot = table_spot.new(rng, kit.pick(hero_seats, rng))
    local raise = kit.pick(OPENS, rng) * spot.blinds[2]
    local plan = { utg = { "raise", raise } }
    local callers = rng:next_int(3) - 1
    for i = 1, callers do plan[CALLER_SEATS[i]] = { "call" } end
    local st = table_spot.until_hero(spot, false, plan)
    local pot = 0
    for _, player in pairs(st.players) do pot = pot + player.committed end
    return spot, st, { raise = raise, pot = pot, callers = callers, blinds = spot.blinds[1] + spot.blinds[2] }
end

local function count_the_pot(rng)
    local spot, _, hand = raised_pot(rng, LATE_SEATS)
    local pot, blinds = hand.pot, hand.blinds
    local slips = { { pot - blinds, "concept" }, { hand.raise + blinds, "reading" }, { pot + hand.raise, "math" },
        { pot - spot.blinds[1], "math" }, { pot + blinds, "math" } }
    local options, answer = number_options(rng, "ex.rules.chips", pot, slips)
    if not options then return nil end
    local params = {
        blinds = { chips = blinds }, raise = { chips = hand.raise }, players = hand.callers + 1,
        pot = { chips = pot },
    }
    return built(spot, kit.text("ex.stacks.pot.ask"), options, answer, kit.text("ex.stacks.pot.explain", params))
end

local function pot_after_call(rng)
    local spot, st, hand = raised_pot(rng, { "sb", "bb" })
    local owed = hand.raise - table_spot.hero_committed(st, spot)
    local total = hand.pot + owed
    local slips = { { hand.pot, "reading" }, { hand.pot + hand.raise, "concept" }, { owed, "reading" },
        { total + spot.blinds[2], "math" }, { total - spot.blinds[1], "math" } }
    local options, answer = number_options(rng, "ex.rules.chips", total, slips)
    if not options then return nil end
    local params = { pot = { chips = hand.pot }, call = { chips = owed }, total = { chips = total } }
    local explain = kit.text("ex.stacks.after.explain", params)
    return built(spot, kit.text("ex.stacks.after.ask"), options, answer, explain)
end

local LEVELS = { own_depth, effective_chips, count_the_pot, effective_blinds, pot_after_call }

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
