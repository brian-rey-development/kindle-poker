local action_kinds = require("poker/core/engine/action_kinds")
local cards = require("poker/core/cards")
local drills = require("poker/coach/drills")
local scene = require("poker/academy/scene")
local util = require("poker/core/util")

local live = {}

-- Families made on the device. Each is a coach drill in the shape of a dataset exercise.
live.FAMILIES = { "pot_odds", "preflop_open", "equity_guess" }
live.LEVEL = 2

local MISTAKES = { pot_odds = "math", preflop_open = "applying", equity_guess = "math" }
local BLINDS = { 5, 10 }
local STACK = 1000
local FLOP_SIZE = 3
-- The scene already shows the cards and the chips, so the question does not repeat them.
local ASKS = {
    pot_odds = "ui.academy.ask.pot_odds", preflop_open = "ui.academy.ask.preflop_open",
    equity_guess = "ui.academy.ask.equity_guess",
}

function live.is_live(family)
    return util.set_of(live.FAMILIES)[family] == true
end

local function folds_before(position)
    local out = {}
    for _, earlier in ipairs(scene.POSITIONS) do
        if earlier == position then break end
        out[#out + 1] = { earlier, action_kinds.FOLD }
    end
    return out
end

-- A pot odds drill is only numbers, so it gets a hand and a flop to look like the spot it describes.
local function with_cards(spot, rng)
    if spot.hole or not spot.pot then return spot end
    local deck = cards.shuffle(cards.deck(), rng)
    local flop_end = cards.HAND_SIZE + FLOP_SIZE
    return util.merge(spot, {
        hole = { unpack(deck, 1, cards.HAND_SIZE) }, board = { unpack(deck, cards.HAND_SIZE + 1, flop_end) },
    })
end

local function scene_of(spot)
    local out = {
        hero = spot.hole and cards.text(spot.hole), board = spot.board and cards.text(spot.board),
        pot = spot.pot, bet = spot.bet,
    }
    if spot.position then
        out.table = { hero = spot.position, blinds = BLINDS, stack = STACK, actions = folds_before(spot.position) }
    end
    return out
end

local function options_of(drill)
    local out = {}
    for index, option in ipairs(drill.options) do
        out[index] = {
            id = option.id, label = { key = option.label_key, params = option.params },
            mistake = option.id ~= drill.answer and MISTAKES[drill.kind] or nil,
        }
    end
    return out
end

-- translate is the language of the screen, which the drill explanations need for the names of the hands.
function live.exercise(family, rng, translate)
    local drill = assert(drills.generate(family, rng))
    local checked = assert(drills.check(drill, drill.answer, translate))
    return {
        scene = scene_of(with_cards(drill.spot, rng)),
        steps = { {
            kind = "choice", ask = { key = ASKS[family] }, options = options_of(drill), answer = drill.answer,
            explain = checked.explain,
        } },
    }
end

return live
