-- Recomputes the answers of the preflop and probability families from the scene alone.
package.path = "poker.koplugin/?.lua;spec/?.lua;" .. package.path

local cards = require("poker/core/cards")
local combos = require("poker/core/combos")
local evaluator = require("poker/core/evaluator")
local rng = require("poker/core/rng")
local equity_table = require("poker/ai/data/preflop_equity")
local reference = require("support/reference_evaluator")

local DATA = "poker.koplugin/poker/academy/data/"
local SAMPLES = 6000
local SAMPLE_SLACK = 0.08
local ACE = 12
local TURN_UNSEEN = 46
local BEHIND = { UTG = 5, HJ = 4, CO = 3, BTN = 2, SB = 1 }
local OPEN_SHARE = { UTG = 0.13, HJ = 0.17, CO = 0.25, BTN = 0.42, SB = 0.4 }
local LABEL_OF = { utg = "UTG", mp = "HJ", co = "CO", btn = "BTN", sb = "SB", bb = "BB" }

local function parse(text)
    return text and assert(cards.parse_list(text)) or {}
end

local function join(first, second)
    local out = { unpack(first) }
    for _, card in ipairs(second) do out[#out + 1] = card end
    return out
end

local function unseen(...)
    local used = {}
    for _, list in ipairs({ ... }) do
        for _, card in ipairs(list) do used[card] = true end
    end
    local out = {}
    for _, card in ipairs(cards.deck()) do
        if not used[card] then out[#out + 1] = card end
    end
    return out
end

local function category(list)
    return reference.category(reference.evaluate(list))
end

local STRONG = { straight = true, flush = true, full_house = true, quads = true, straight_flush = true }

local function answer_of(step)
    for _, option in ipairs(step.options) do
        if option.id == step.answer then return option.label end
    end
end

local function holes(scene)
    return parse(scene.hands[1].cards), parse(scene.hands[2].cards)
end

local function share_of(a, b, board)
    local first, second = evaluator.evaluate(join(a, board)), evaluator.evaluate(join(b, board))
    if first == second then return 0.5 end
    return first > second and 1 or 0
end

local function preflop_share(a, b, seed)
    local random, deck, total = rng.new(seed), unseen(a, b), 0
    for _ = 1, SAMPLES do
        total = total + share_of(a, b, { unpack(cards.shuffle(deck, random), 1, 5) })
    end
    return total / SAMPLES
end

local function flop_share(a, b, board)
    local deck, total, count = unseen(a, b, board), 0, 0
    for i = 1, #deck - 1 do
        for j = i + 1, #deck do
            total, count = total + share_of(a, b, join(board, { deck[i], deck[j] })), count + 1
        end
    end
    return total / count
end

local function strong_outs(scene)
    local hero, board = parse(scene.hero), parse(scene.board)
    local count = 0
    for _, card in ipairs(unseen(hero, board)) do
        if STRONG[category(join(join(hero, board), { card }))] then count = count + 1 end
    end
    return count
end

local function river_winners(scene)
    local a, b = holes(scene)
    local board, count = parse(scene.board), 0
    for _, card in ipairs(unseen(a, b, board)) do
        local river = join(board, { card })
        if reference.evaluate(join(a, river)) > reference.evaluate(join(b, river)) then count = count + 1 end
    end
    return count
end

local function kind_of(hole)
    local first, second = cards.rank(hole[1]), cards.rank(hole[2])
    if first == second then return "pair" end
    assert(not (math.max(first, second) == ACE and math.min(first, second) == 0), "ace and two is ambiguous")
    local connected = math.abs(first - second) == 1
    if cards.suit(hole[1]) == cards.suit(hole[2]) then return connected and "suitedConnector" or "suited" end
    return connected and "connector" or "offsuit"
end

local function ways_to_deal(hole)
    local first, second = cards.rank(hole[1]), cards.rank(hole[2])
    local want = { math.max(first, second), math.min(first, second) }
    local suited, count = cards.suit(hole[1]) == cards.suit(hole[2]), 0
    local deck = cards.deck()
    for i = 1, #deck - 1 do
        for j = i + 1, #deck do
            local high = math.max(cards.rank(deck[i]), cards.rank(deck[j]))
            local low = math.min(cards.rank(deck[i]), cards.rank(deck[j]))
            local same = cards.suit(deck[i]) == cards.suit(deck[j])
            if high == want[1] and low == want[2] and same == suited then count = count + 1 end
        end
    end
    return count
end

local function top_share(hole, seat)
    local class = combos.class_of(hole[1], hole[2])
    local mine, total = equity_table[class][BEHIND[seat]], 0
    for other = 1, combos.CLASS_COUNT do
        local value = equity_table[other][BEHIND[seat]]
        if value > mine or (value == mine and other <= class) then total = total + #combos.class_combos(other) end
    end
    return total / combos.COUNT
end

local STARTING = {
    function(exercise, step)
        assert.are.equal("ex.starting_hands.kind." .. kind_of(parse(exercise.scene.hero)), answer_of(step).key)
    end,
    function(exercise, step)
        assert.are.equal(ways_to_deal(parse(exercise.scene.hero)), answer_of(step).params.count, exercise.id)
    end,
    function(exercise, step)
        local a, b = holes(exercise.scene)
        assert.are.equal(preflop_share(a, b, 7) > 0.5 and "a" or "b", step.answer, exercise.id)
    end,
}

local function check_guess(exercise, step)
    local a, b = holes(exercise.scene)
    local guess = answer_of(step).params.share / 100
    assert(math.abs(preflop_share(a, b, 11) - guess) <= SAMPLE_SLACK, exercise.id)
end
STARTING[4], STARTING[5] = check_guess, check_guess

local function check_opening(exercise, step)
    local seat = LABEL_OF[exercise.scene.table.hero]
    local opens = top_share(parse(exercise.scene.hero), seat) <= OPEN_SHARE[seat]
    assert.are.equal(opens and "raise" or "fold", step.answer, exercise.id)
end

local function position_of(label)
    for position, name in pairs(LABEL_OF) do
        if name == label then return position end
    end
end

local function stack_of(spot, position)
    return spot.stacks and spot.stacks[position] or spot.stack
end

local function effective(spot, step)
    return math.min(stack_of(spot, spot.hero), stack_of(spot, position_of(step.ask.params.seat)))
end

-- Chips in the middle before the flop and what the hero has already put in.
local function pot_of(spot)
    local committed = { sb = spot.blinds[1], bb = spot.blinds[2] }
    local bet = spot.blinds[2]
    for _, move in ipairs(spot.actions or {}) do
        if move[2] == "raise" then bet = move[3] end
        if move[2] == "raise" or move[2] == "call" then committed[move[1]] = bet end
    end
    local pot = 0
    for _, chips in pairs(committed) do pot = pot + chips end
    return pot, bet - (committed[spot.hero] or 0)
end

local STACKS = {
    function(spot) return stack_of(spot, spot.hero) / spot.blinds[2] end,
    function(spot, step) return effective(spot, step) end,
    function(spot) return (pot_of(spot)) end,
    function(spot, step) return effective(spot, step) / spot.blinds[2] end,
    function(spot)
        local pot, owed = pot_of(spot)
        return pot + owed
    end,
}

local function need(scene)
    return scene.bet / (scene.pot + 2 * scene.bet)
end

local function whole(share)
    return math.floor(share * 100 + 0.5)
end

local function expected_value(scene, share)
    return share / 100 * (scene.pot + scene.bet) - (100 - share) / 100 * scene.bet
end

local POT_MATH = {
    function(scene, step) assert.are.equal(scene.pot + 2 * scene.bet, answer_of(step).params.amount.chips) end,
    function(scene, step) assert.are.equal(whole(need(scene)), answer_of(step).params.share) end,
    function(scene, step)
        assert.are.equal(step.ask.params.share / 100 > need(scene) and "call" or "fold", step.answer)
    end,
    function(scene, step)
        assert.are.equal(strong_outs(scene) / TURN_UNSEEN > need(scene) and "call" or "fold", step.answer)
    end,
    function(scene, step)
        local value = expected_value(scene, step.ask.params.share)
        local label = answer_of(step)
        assert.are.equal(value > 0 and "ex.pot_math.value.win" or "ex.pot_math.value.lose", label.key)
        assert(math.abs(label.params.amount.chips - math.abs(value)) < 0.001)
    end,
}

local function check_rule(exercise, step)
    local outs = strong_outs(exercise.scene)
    local per_out = #parse(exercise.scene.board) == 3 and 4 or 2
    assert.are.equal(outs * per_out, answer_of(step).params.share, exercise.id)
    if step.ask.params then assert.are.equal(outs, step.ask.params.count, exercise.id) end
end

local CHANCES = {
    check_rule, check_rule, check_rule,
    function(exercise, step)
        local a, b = holes(exercise.scene)
        local share = flop_share(a, b, parse(exercise.scene.board))
        assert.are.equal(share > 0.5 and "a" or "b", step.answer, exercise.id)
    end,
    function(exercise, step)
        local a, b = holes(exercise.scene)
        local share = flop_share(a, b, parse(exercise.scene.board))
        assert(math.abs(share - answer_of(step).params.share / 100) <= 0.07, exercise.id)
    end,
}

-- Cards that turn the hand into what the question names.
local NAMED_OUTS = {
    ["ex.outs.flush.ask"] = function(made) return made == "flush" or made == "straight_flush" end,
    ["ex.outs.straight.ask"] = function(made) return made == "straight" end,
    ["ex.outs.combo.ask"] = function(made) return STRONG[made] end,
    ["ex.outs.set.ask"] = function(made) return made == "trips" end,
    ["ex.outs.twoPair.ask"] = function(made) return made == "full_house" end,
}

local function matching_ranks(scene)
    local hero = parse(scene.hero)
    local count = 0
    for _, card in ipairs(unseen(hero, parse(scene.board))) do
        local rank = cards.rank(card)
        if rank == cards.rank(hero[1]) or rank == cards.rank(hero[2]) then count = count + 1 end
    end
    return count
end

local function outs_for(exercise, step)
    local scene = exercise.scene
    if scene.hands then return river_winners(scene) end
    local fits = NAMED_OUTS[step.ask.key]
    if not fits then return matching_ranks(scene) end
    local hand, count = join(parse(scene.hero), parse(scene.board)), 0
    for _, card in ipairs(unseen(hand)) do
        if fits(category(join(hand, { card }))) then count = count + 1 end
    end
    return count
end

local function each(family, visit)
    for level = 1, 5 do
        local list = dofile(DATA .. family .. "_" .. level .. ".lua")
        assert.is_true(#list > 0)
        for _, exercise in ipairs(list) do visit(level, exercise, exercise.steps[1]) end
    end
end

describe("the preflop and probability answers", function()
    it("matches the cards in starting_hands", function()
        each("starting_hands", function(level, exercise, step) STARTING[level](exercise, step) end)
    end)

    it("matches the opening chart", function()
        each("opening", function(_, exercise, step) check_opening(exercise, step) end)
    end)

    it("matches the chips on the table in stacks", function()
        each("stacks", function(level, exercise, step)
            local right = answer_of(step).params.amount.chips
            assert.are.equal(STACKS[level](exercise.scene.table, step), right, exercise.id)
        end)
    end)

    it("counts the same outs", function()
        each("outs", function(_, exercise, step)
            assert.are.equal(outs_for(exercise, step), answer_of(step).params.count, exercise.id)
        end)
    end)

    it("matches the odds in chances", function()
        each("chances", function(level, exercise, step) CHANCES[level](exercise, step) end)
    end)

    it("matches the arithmetic in pot_math", function()
        each("pot_math", function(level, exercise, step) POT_MATH[level](exercise.scene, step) end)
    end)
end)
