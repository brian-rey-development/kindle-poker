local cards = require("poker/core/cards")
local format = require("poker/ui/format")

local demo_records = {}

local HAND_NUMBER = 24
local CONFIG = { seats = 3, small_blind = 25, big_blind = 50, ante = 0 }
local ROSTER = {
    { seat = 1, name = "Vos" },
    { seat = 2, name = "Tomás Aguirre", profile_id = "lag", character_id = "ch_002" },
    { seat = 3, name = "Rocío Ferrante", profile_id = "rock", character_id = "ch_001" },
}

local function parse(text)
    return assert(cards.parse_list(text))
end

local function acted(seat, action, to, added)
    return { type = "acted", seat = seat, action = action, to = to, added = added }
end

local function events()
    return {
        { type = "hand_started", hand_number = HAND_NUMBER, button = 1, stacks = { 20000, 18500, 21000 },
            config = CONFIG },
        { type = "blind_posted", seat = 2, amount = 25, kind = "small" },
        { type = "blind_posted", seat = 3, amount = 50, kind = "big" },
        { type = "hole_dealt", seat = 1, cards = parse("Qh Qc") },
        acted(1, "raise", 150, 150), acted(2, "call", 150, 125), acted(3, "fold", 0, 0),
        { type = "street_dealt", street = "flop", cards = parse("Kh 9c 2d") },
        acted(2, "check", 0, 0), acted(1, "bet", 200, 200), acted(2, "raise", 600, 600), acted(1, "call", 600, 400),
        { type = "street_dealt", street = "turn", cards = parse("2s") },
        acted(2, "check", 0, 0), acted(1, "check", 0, 0),
        { type = "street_dealt", street = "river", cards = parse("7d") },
        acted(2, "bet", 900, 900), acted(1, "fold", 0, 0),
        { type = "pot_awarded", pot_index = 1, amount = 2450, winners = { 2 } },
        { type = "hand_ended", stacks = { 19250, 19300, 20950 } },
    }
end

local function reviews()
    return {
        { street = "preflop", chosen = { type = "raise", amount = 150 }, verdict = "good", equity = 0.8, pot_odds = 0,
            explain = { key = "ui.demo.review.open", params = {} } },
        { street = "flop", chosen = { type = "call" }, verdict = "questionable", equity = 0.31, pot_odds = 0.25,
            explain = { key = "ui.demo.review.call", params = {} } },
        { street = "river", chosen = { type = "fold" }, verdict = "good", equity = 0.12, pot_odds = 0.27,
            explain = { key = "ui.demo.review.fold", params = {} } },
    }
end

function demo_records.hand_record()
    return { version = 1, hand_number = HAND_NUMBER, mode = "cash", roster = ROSTER, events = events(),
        review = reviews() }
end

local function pot_odds_drill()
    return {
        kind = "pot_odds",
        prompt = { key = "ui.demo.drill.pot_odds_prompt",
            params = { bet = format.money(120), pot = format.money(340) } },
        spot = { hole = parse("Ah 9h"), board = parse("Kh 7h 2c"), pot = 340, bet = 120, position = "btn" },
        options = {
            { id = "call", label_key = "ui.demo.drill.call" }, { id = "fold", label_key = "ui.demo.drill.fold" },
        },
        answer = "call",
        explain = { key = "ui.demo.drill.pot_odds_explain",
            params = { call = format.money(120), pot = format.money(460), needed = format.percent(0.21),
                equity = format.percent(0.35) } },
    }
end

local function best_hand_drill()
    return {
        kind = "best_hand", prompt = { key = "ui.demo.drill.best_hand_prompt", params = {} },
        spot = { hands = { parse("Th Jc"), parse("Kh Kc") }, board = parse("9h 8d 7c 2s Kd") },
        options = {
            { id = "a", label_key = "ui.demo.drill.hand_a" }, { id = "b", label_key = "ui.demo.drill.hand_b" },
        },
        answer = "a", explain = { key = "ui.demo.drill.best_hand_explain", params = {} },
    }
end

function demo_records.drill(kind)
    local drill = kind == "best_hand" and best_hand_drill() or pot_odds_drill()
    drill.kind = kind
    return drill
end

function demo_records.check(drill)
    return function(option_id)
        return { correct = option_id == drill.answer, explain = drill.explain }
    end
end

return demo_records
