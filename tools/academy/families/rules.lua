local actions = require("poker/core/engine/actions")
local kit = require("academy/kit")
local serialize = require("academy/serialize")
local table_spot = require("academy/table_spot")

local family = { id = "rules", counts = { 15, 20, 20, 20, 20 } }

local WRONG_AMOUNTS = 3
local OPEN_SIZES = { 3, 4, 5 }
local OPENERS = { "utg", "mp" }
local LATE = { "co", "btn" }
local BLIND_SEATS = { "sb", "bb" }
local MOVE_LABELS = {
    check = "ex.action.check", call = "ex.action.call", bet = "ex.action.bet", raise = "ex.action.raise",
}
local MOVES = { "check", "call", "bet", "raise" }
local WRONG_MOVES = 2

local function exercise(rng, spot, flop, step)
    return { scene = table_spot.scene(rng, spot, flop), steps = { step } }
end

local function move_options(rng, legal, right)
    local wrongs = {}
    for _, move in ipairs(MOVES) do
        if not legal[move] and #wrongs < WRONG_MOVES then
            wrongs[#wrongs + 1] = { label = kit.text(MOVE_LABELS[move]), mistake = "concept" }
        end
    end
    return kit.options(rng, { label = kit.text(MOVE_LABELS[right]) }, wrongs)
end

-- Four situations that differ in whether the hero owes chips.
local SITUATIONS = {
    function(rng)
        return table_spot.new(rng, kit.pick({ "utg", "mp", "co", "btn", "sb" }, rng)), false, {},
            "ex.rules.valid.blind"
    end,
    function(rng)
        return table_spot.new(rng, kit.pick(table_spot.POSTFLOP_ORDER, rng)), true, {}, "ex.rules.valid.open"
    end,
    function(rng)
        local spot = table_spot.new(rng, kit.pick({ "utg", "mp", "co", "btn" }, rng))
        return spot, true, { [kit.pick(BLIND_SEATS, rng)] = { "bet", spot.blinds[2] * kit.pick(OPEN_SIZES, rng) } },
            "ex.rules.valid.facing"
    end,
    function(rng)
        local limper = kit.pick({ "utg", "mp", "co", "btn" }, rng)
        return table_spot.new(rng, "bb"), false, { [limper] = { "call" } }, "ex.rules.valid.paid"
    end,
}

local function valid_move(rng, n)
    local spot, flop, plan, explain = kit.rotate(SITUATIONS, n)(rng)
    local legal = actions.legal(table_spot.until_hero(spot, flop, plan))
    local options, answer = move_options(rng, legal, legal.check and "check" or "call")
    local step = kit.choice(kit.text("ex.rules.valid.ask"), options, answer, kit.text(explain))
    return exercise(rng, spot, flop, step)
end

-- Takes the first candidates that are above the floor, differ from the answer and from each other.
local function amount_options(rng, key, right, candidates, floor, mistake)
    local seen, wrongs = { [right] = true }, {}
    for _, amount in ipairs(candidates) do
        if amount > floor and not seen[amount] and #wrongs < WRONG_AMOUNTS then
            seen[amount] = true
            wrongs[#wrongs + 1] = { label = kit.text(key, { amount = { chips = amount } }), mistake = mistake }
        end
    end
    if #wrongs < WRONG_AMOUNTS then return nil end
    return kit.options(rng, { label = kit.text(key, { amount = { chips = right } }) }, wrongs)
end

local function facing_raise(rng)
    local spot = table_spot.new(rng, kit.pick(BLIND_SEATS, rng))
    local raise = spot.blinds[2] * kit.pick(OPEN_SIZES, rng)
    return spot, { [kit.pick({ "utg", "mp", "co", "btn" }, rng)] = { "raise", raise } }
end

local function facing_reraise(rng)
    local spot = table_spot.new(rng, kit.pick(OPENERS, rng))
    local open = spot.blinds[2] * kit.pick(OPEN_SIZES, rng)
    return spot, { [spot.hero] = { "raise", open }, [kit.pick(LATE, rng)] = { "raise", open * 3 } }
end

local function to_call(rng, n)
    local spot, plan = (n % 2 == 1 and facing_raise or facing_reraise)(rng)
    local st = table_spot.until_hero(spot, false, plan)
    local total, paid = actions.legal(st).call, table_spot.hero_committed(st, spot)
    local need = total - paid
    local candidates = { total, total + paid, paid, need * 2, need + spot.blinds[2] }
    local options, answer = amount_options(rng, "ex.rules.chips", need, candidates, 0, "math")
    if not options then return nil end
    local explain = kit.text("ex.rules.toCall.explain", {
        bet = { chips = total }, paid = { chips = paid }, need = { chips = need },
    })
    return exercise(rng, spot, false, kit.choice(kit.text("ex.rules.toCall.ask"), options, answer, explain))
end

local function min_raise_exercise(rng, spot, flop, plan, extra)
    local st = table_spot.until_hero(spot, flop, plan)
    local current, minimum = st.current_bet, actions.legal(st).raise.min
    local blind = spot.blinds[2]
    local candidates = { current + blind, current * 2, extra, current * 3, minimum + blind }
    local options, answer = amount_options(rng, "ex.rules.raiseTo", minimum, candidates, current, "concept")
    if not options then return nil end
    local explain = kit.text("ex.rules.minRaise.explain", {
        size = { chips = minimum - current }, min = { chips = minimum },
    })
    return exercise(rng, spot, flop, kit.choice(kit.text("ex.rules.minRaise.ask"), options, answer, explain))
end

local function one_raise(rng, n)
    local flop = n % 2 == 0
    local spot = table_spot.new(rng, kit.pick({ "btn", "co" }, rng))
    local size = spot.blinds[2] * kit.pick(OPEN_SIZES, rng)
    local bettor = flop and kit.pick(BLIND_SEATS, rng) or kit.pick(OPENERS, rng)
    local plan = { [bettor] = { flop and "bet" or "raise", size } }
    return min_raise_exercise(rng, spot, flop, plan, size + math.floor(size / 2))
end

local function two_raises(rng, n)
    local flop = n % 2 == 0
    local spot = table_spot.new(rng, kit.pick(flop and { "co", "btn" } or BLIND_SEATS, rng))
    local first = spot.blinds[2] * kit.pick(OPEN_SIZES, rng)
    local second = first * 2 + spot.blinds[2] * kit.pick(OPEN_SIZES, rng)
    local plan = flop and { sb = { "bet", first }, bb = { "raise", second } }
        or { utg = { "raise", first }, co = { "raise", second } }
    return min_raise_exercise(rng, spot, flop, plan, second + first)
end

local function reopen_options(can_raise)
    local options = {
        { id = "yes", label = kit.text("ex.rules.reopen.yes") },
        { id = "no", label = kit.text("ex.rules.reopen.no") },
    }
    options[can_raise and 2 or 1].mistake = "applying"
    return options, can_raise and "yes" or "no"
end

-- Ten cases in a mixed order, so the answer cannot be guessed from the exercise number.
-- "short" adds less than a full raise, and "alone" is a full raise with nobody left to bet against.
local REOPEN_CASES = { "short", "full", "full", "short", "alone", "short", "full", "alone", "full", "short" }
local REOPEN_EXPLAIN = {
    short = "ex.rules.reopen.short", full = "ex.rules.reopen.full", alone = "ex.rules.reopen.alone",
}

local function all_in_extra(rng, blind, short)
    if short then return blind / 2 * kit.pick({ 1, 2, 3 }, rng) end
    return blind * (1 + kit.pick({ 1, 2, 3 }, rng))
end

local function reopen(rng, n)
    local case = kit.rotate(REOPEN_CASES, n)
    local spot = table_spot.new(rng, kit.pick(OPENERS, rng))
    local blind, shover = spot.blinds[2], kit.pick(LATE, rng)
    local open, extra = blind * 3, all_in_extra(rng, blind, case == "short")
    spot.stacks = { [shover] = open + extra }
    local plan = { [spot.hero] = { "raise", open }, [shover] = { "all_in", open + extra } }
    if case ~= "alone" then plan.bb = { "call" } end
    local options, answer = reopen_options(actions.legal(table_spot.until_hero(spot, false, plan)).raise ~= nil)
    local explain = kit.text(REOPEN_EXPLAIN[case], { extra = { chips = extra }, size = { chips = blind * 2 } })
    return exercise(rng, spot, false, kit.choice(kit.text("ex.rules.reopen.ask"), options, answer, explain))
end

local LEVELS = { valid_move, to_call, one_raise, two_raises, reopen }

-- The question about moves ignores chip sizes. The others are the same question when their numbers match.
function family.signature(built)
    local step = built.steps[1]
    if step.ask.key == "ex.rules.valid.ask" then return table_spot.shape(built) end
    return step.ask.key .. serialize.inline(step.explain)
end

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
