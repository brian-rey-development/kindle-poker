-- pot is what was in the middle before the rival bet, the same reading the in-game coach uses.
local kit = require("academy/kit")
local odds = require("academy/odds")

local family = { id = "pot_math" }

local POTS = { 40, 60, 80, 100, 120, 150, 160, 200, 240, 300, 400, 500, 600, 800, 900, 1200 }
local FRACTIONS = { 1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4, 1, 2 }
-- A draw rarely gets the right price from a big bet, so this level also offers small ones.
local SMALL_FRACTIONS = { 1 / 10, 1 / 8, 1 / 6, 1 / 4, 1 / 2, 1 }
local BET_STEP = 5
local TURN, UNSEEN_ON_TURN = 4, 46
local CALL_GAP, DRAW_GAP = 0.08, 0.05

local function offer(rng, fractions)
    local pot = kit.pick(POTS, rng)
    local bet = math.floor(pot * kit.pick(fractions or FRACTIONS, rng) + 0.5)
    if bet % BET_STEP ~= 0 then return nil end
    return pot, bet
end

local function whole(share)
    return math.floor(share * 100 + 0.5)
end

local function distinct_options(rng, right, slips)
    local seen, wrongs = { [right.value] = true }, {}
    for _, slip in ipairs(slips) do
        if #wrongs < 3 and slip.value > 0 and not seen[slip.value] then
            seen[slip.value] = true
            wrongs[#wrongs + 1] = { label = slip.label, mistake = slip.mistake }
        end
    end
    if #wrongs < 2 then return nil end
    return kit.options(rng, { label = right.label }, wrongs)
end

local function chips(value, mistake)
    return { value = value, label = kit.text("ex.rules.chips", { amount = { chips = value } }), mistake = mistake }
end

local function final_pot(rng)
    local pot, bet = offer(rng)
    if not pot then return nil end
    local total = pot + 2 * bet
    local options, answer = distinct_options(rng, chips(total), {
        chips(pot + bet, "concept"), chips(pot, "reading"), chips(2 * bet, "reading"), chips(pot + 3 * bet, "math"),
    })
    if not options then return nil end
    local params = { pot = { chips = pot }, bet = { chips = bet }, total = { chips = total } }
    local step = kit.choice(kit.text("ex.pot_math.total.ask"), options, answer,
        kit.text("ex.pot_math.total.explain", params))
    return { scene = { pot = pot, bet = bet }, steps = { step } }
end

local function share_option(ratio, mistake)
    local value = whole(ratio)
    return { value = value, label = kit.text("ex.pot_math.percent", { share = value }), mistake = mistake }
end

local function share_needed(rng)
    local pot, bet = offer(rng)
    if not pot then return nil end
    local total = pot + 2 * bet
    local options, answer = distinct_options(rng, share_option(bet / total), {
        share_option(bet / pot, "concept"), share_option(bet / (pot + bet), "concept"),
        share_option(pot / total, "math"), share_option(0.5, "concept"),
    })
    if not options or #options < 4 then return nil end
    local params = { bet = { chips = bet }, total = { chips = total }, share = whole(bet / total) }
    local step = kit.choice(kit.text("ex.pot_math.need.ask"), options, answer,
        kit.text("ex.pot_math.need.explain", params))
    return { scene = { pot = pot, bet = bet }, steps = { step } }
end

local function call_or_fold(answer)
    local options = {
        { id = "call", label = kit.text("ex.action.call") },
        { id = "fold", label = kit.text("ex.action.fold") },
    }
    options[answer == "call" and 2 or 1].mistake = "math"
    return options
end

local CALL_EXPLAIN = { call = "ex.pot_math.decide.call", fold = "ex.pot_math.decide.fold" }

local function with_known_share(rng, n)
    local pot, bet = offer(rng)
    if not pot then return nil end
    local need = bet / (pot + 2 * bet)
    local share = 5 * rng:next_int(15)
    local answer = share / 100 > need and "call" or "fold"
    if math.abs(share / 100 - need) < CALL_GAP or (answer == "call") ~= kit.rotate(kit.MIXED, n) then
        return nil
    end
    local explain = kit.text(CALL_EXPLAIN[answer], { share = share, need = whole(need) })
    local ask = kit.text("ex.pot_math.known.ask", { share = share })
    local step = kit.choice(ask, call_or_fold(answer), answer, explain)
    return { scene = { pot = pot, bet = bet }, steps = { step } }
end

-- The slots where kit.MIXED asks for a call hold the draws that can get a good price.
local DRAWS = { "gutshot", "open", "flush", "gutshot", "open", "combo", "gutshot", "flush", "flush", "combo" }
local DRAW_EXPLAIN = { call = "ex.pot_math.draw.call", fold = "ex.pot_math.draw.fold" }

local function with_a_draw(rng, n)
    local spot = odds.draw(rng, TURN, kit.rotate(DRAWS, n))
    local pot, bet = offer(rng, SMALL_FRACTIONS)
    if not (spot and pot) then return nil end
    local need, share = bet / (pot + 2 * bet), spot.outs / UNSEEN_ON_TURN
    local answer = share > need and "call" or "fold"
    if math.abs(share - need) < DRAW_GAP or (answer == "call") ~= kit.rotate(kit.MIXED, n) then return nil end
    local scene = odds.scene(spot)
    scene.pot, scene.bet = pot, bet
    local params = { count = spot.outs, share = spot.outs * 2, need = whole(need) }
    -- The rule of two has to point the same way as the exact count, or the lesson would mislead.
    if (spot.outs * 2 > whole(need)) ~= (answer == "call") then return nil end
    local step = kit.choice(kit.text("ex.pot_math.draw.ask"), call_or_fold(answer), answer,
        kit.text(DRAW_EXPLAIN[answer], params))
    return { scene = scene, steps = { step } }
end

local SHARES = { 20, 25, 30, 40, 50, 60, 70, 75, 80 }

local function money(value)
    local key = value > 0 and "ex.pot_math.value.win" or "ex.pot_math.value.lose"
    if value == 0 then return kit.text("ex.pot_math.value.even") end
    return kit.text(key, { amount = { chips = math.abs(value) } })
end

local function value_options(rng, value, slips)
    local seen, wrongs = { [value] = true }, {}
    for _, slip in ipairs(slips) do
        if #wrongs < 3 and slip % 1 == 0 and not seen[slip] then
            seen[slip] = true
            wrongs[#wrongs + 1] = { label = money(slip), mistake = "math" }
        end
    end
    if #wrongs < 3 then return nil end
    return kit.options(rng, { label = money(value) }, wrongs)
end

-- What a call is worth on average: what you win when you win, minus what you pay when you lose.
local function average_value(rng, n)
    local pot, bet = offer(rng)
    if not pot then return nil end
    local share = kit.pick(SHARES, rng)
    local won, lost = share * (pot + bet) / 100, (100 - share) * bet / 100
    local value = won - lost
    if value % 1 ~= 0 or value == 0 or (value > 0) ~= kit.rotate(kit.MIXED, n) then return nil end
    local options, answer = value_options(rng, value, { -value, won, 0, -lost, share * pot / 100 - lost })
    if not options then return nil end
    local params = {
        share = share, rest = 100 - share, win = { chips = pot + bet }, bet = { chips = bet },
        won = { chips = won }, lost = { chips = lost },
    }
    local ask = kit.text("ex.pot_math.value.ask", { share = share })
    local explain = kit.text(value > 0 and "ex.pot_math.value.gain" or "ex.pot_math.value.loss", params)
    return { scene = { pot = pot, bet = bet }, steps = { kit.choice(ask, options, answer, explain) } }
end

local LEVELS = { final_pot, share_needed, with_known_share, with_a_draw, average_value }

function family.build(level, rng, n)
    return LEVELS[level](rng, n)
end

return family
