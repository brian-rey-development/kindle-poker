-- Counting over the cards nobody has seen yet.
local cards = require("poker/core/cards")
local evaluator = require("poker/core/evaluator")
local kit = require("academy/kit")

local odds = {}

local RUNOUT = 5
local TURN = 4
local ALMOST = 4

function odds.unseen(...)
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

local function share(a, b, board)
    local first, second = evaluator.evaluate(kit.join(a, board)), evaluator.evaluate(kit.join(b, board))
    if first == second then return 0.5 end
    return first > second and 1 or 0
end

local function tally_of(share_a, tally)
    tally.total = tally.total + share_a
    tally.count = tally.count + 1
    if share_a == 0.5 then tally.ties = tally.ties + 1 end
end

-- Share of the pot that a wins, and how often it is split, over every way of finishing the board.
function odds.exact(a, b, board)
    local deck, tally = odds.unseen(a, b, board), { total = 0, count = 0, ties = 0 }
    for i = 1, #deck do
        local last = #board == TURN and i or #deck
        for j = i + (#board == TURN and 0 or 1), last do
            local runout = kit.join(board, #board == TURN and { deck[i] } or { deck[i], deck[j] })
            tally_of(share(a, b, runout), tally)
        end
    end
    return tally.total / tally.count, tally.ties / tally.count
end

-- The same share before the flop, where dealing every board is too slow.
function odds.sampled(a, b, rng, samples)
    local deck, tally = odds.unseen(a, b), { total = 0, count = 0, ties = 0 }
    for _ = 1, samples do
        local board = {}
        for i = 1, RUNOUT do
            local pick = i - 1 + rng:next_int(#deck - i + 1)
            deck[i], deck[pick] = deck[pick], deck[i]
            board[i] = deck[i]
        end
        tally_of(share(a, b, board), tally)
    end
    return tally.total / tally.count, tally.ties / tally.count
end

local function makes_straight_or_better(list)
    return kit.STRENGTH[kit.category(list)] >= kit.STRENGTH.straight
end

-- Next cards that give the hero a straight or better, or nil if the board alone can get there.
local function strong_outs(hole, board)
    local count = 0
    for _, card in ipairs(odds.unseen(hole, board)) do
        local shared = kit.join(board, { card })
        if #shared >= RUNOUT and makes_straight_or_better(shared) then return nil end
        if makes_straight_or_better(kit.join(hole, shared)) then count = count + 1 end
    end
    return count
end

local function flush_draw(hole, all)
    local counts = kit.tally(all, cards.suit)
    return cards.suit(hole[1]) == cards.suit(hole[2]) and counts[cards.suit(hole[1])] == ALMOST
end

local DRAWS = {
    flush = { suited = true, outs = { [9] = true } },
    open = { suited = false, outs = { [8] = true } },
    gutshot = { suited = false, outs = { [4] = true } },
    combo = { suited = true, outs = { [12] = true, [15] = true } },
}

-- A hand with nothing made yet that is waiting for one card, of the kind asked for.
function odds.draw(rng, board_size, kind)
    local want = DRAWS[kind]
    local hole, board = kit.deal(rng, kit.HOLE_SIZE, board_size)
    local all = kit.join(hole, board)
    if flush_draw(hole, all) ~= want.suited or kit.category(all) ~= "high_card" then return nil end
    if not want.suited and kit.longest_suit(all) >= ALMOST then return nil end
    local outs = strong_outs(hole, board)
    if not (outs and want.outs[outs]) then return nil end
    return { hole = hole, board = board, outs = outs, kind = kind }
end

function odds.scene(spot)
    return { hero = cards.text(spot.hole), board = cards.text(spot.board) }
end

return odds
