-- One complete heads-up hand that every line codes against until the engine exists.
-- Hero (seat 1) is on the button, raises preflop, bets the flop and the bot folds.
local cards = require("poker/core/cards")

local C = function(text) return (cards.parse(text)) end

local config = { seats = 2, small_blind = 25, big_blind = 50, ante = 0 }
local hero_hole = { C("As"), C("Kd") }
local bot_hole = { C("7h"), C("7c") }
local flop = { C("Kh"), C("9c"), C("2d") }

local function remaining_deck()
    local used = {}
    for _, group in ipairs({ hero_hole, bot_hole, flop }) do
        for _, card in ipairs(group) do used[card] = true end
    end
    local deck = {}
    for _, card in ipairs(flop) do deck[#deck + 1] = card end
    for card = 0, 51 do
        if not used[card] then deck[#deck + 1] = card end
    end
    return deck
end

local events = {
    { type = "hand_started", hand_number = 1, button = 1, stacks = { 10000, 10000 }, config = config },
    { type = "blind_posted", seat = 1, amount = 25, kind = "small" },
    { type = "blind_posted", seat = 2, amount = 50, kind = "big" },
    { type = "hole_dealt", seat = 1, cards = hero_hole },
    { type = "hole_dealt", seat = 2, cards = bot_hole },
    { type = "acted", seat = 1, action = "raise", to = 150, added = 125, stack_after = 9850 },
    { type = "acted", seat = 2, action = "call", to = 150, added = 100, stack_after = 9850,
      reason = { line = "pot_odds", equity = 0.47, pot_odds = 0.25, note_key = "ai.reason.pair_defends" } },
    { type = "street_dealt", street = "flop", cards = flop },
    { type = "acted", seat = 2, action = "check", to = 0, added = 0, stack_after = 9850,
      reason = { line = "fold_weak", equity = 0.12, pot_odds = 0, note_key = "ai.reason.overcard_on_board" } },
    { type = "acted", seat = 1, action = "bet", to = 200, added = 200, stack_after = 9650 },
    { type = "acted", seat = 2, action = "fold", to = 0, added = 0, stack_after = 9850,
      reason = { line = "fold_weak", equity = 0.12, pot_odds = 0.29, note_key = "ai.reason.beaten" } },
    { type = "uncalled_returned", seat = 1, amount = 200 },
    { type = "pot_awarded", pot_index = 1, amount = 300, winners = { 1 } },
    { type = "hand_ended", stacks = { 10150, 9850 } },
}

-- The state when the hero must act preflop: blinds posted, cards dealt, nobody acted yet.
local preflop_hero_to_act = {
    config = config,
    hand_number = 1,
    button = 1,
    street = "preflop",
    board = {},
    deck = remaining_deck(),
    players = {
        { seat = 1, stack = 9975, hole = hero_hole, status = "active", committed = 25, total_committed = 25 },
        { seat = 2, stack = 9950, hole = bot_hole, status = "active", committed = 50, total_committed = 50 },
    },
    to_act = 1,
    current_bet = 50,
    min_raise = 50,
    pots = {},
    log = { events[1], events[2], events[3], events[4], events[5] },
}

local legal_preflop_hero = {
    fold = true,
    check = false,
    call = 50,
    raise = { min = 100, max = 10000 },
    all_in = 10000,
}

local hand_record = {
    version = 1,
    hand_number = 1,
    mode = "cash",
    roster = {
        { seat = 1, name = "Vos" },
        { seat = 2, name = "Rocío Ferrante", character_id = "ch_001", profile_id = "rock", difficulty = "normal" },
    },
    events = events,
    review = {
        {
            street = "preflop",
            chosen = { type = "raise", amount = 150 },
            verdict = "good",
            ev = { fold = -25, call = 18, raise = 41 },
            equity = 0.66,
            pot_odds = 0.25,
            explain = { key = "coach.review.value_raise", params = { equity = 66 } },
        },
        {
            street = "flop",
            chosen = { type = "bet", amount = 200 },
            verdict = "good",
            ev = { check = 95, bet = 160 },
            equity = 0.88,
            pot_odds = 0,
            explain = { key = "coach.review.value_bet", params = { equity = 88 } },
        },
    },
}

return {
    config = config,
    events = events,
    preflop_hero_to_act = preflop_hero_to_act,
    legal_preflop_hero = legal_preflop_hero,
    hand_record = hand_record,
}
