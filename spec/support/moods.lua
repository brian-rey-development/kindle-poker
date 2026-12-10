-- Scripted three-seat hands that heat up or cool down a seat's mood, for the specs that need a moody table.
local cash = require("poker/modes/cash")
local harness = require("core/engine/harness")
local session = require("poker/core/engine/session")

local moods = {}

moods.SEATS = 3
moods.VICTIM, moods.WINNER = 2, 3

local STACK = 1000
local MAX_COOLING_HANDS = 40
local FLUSH_BOARD = "Kc Kd 4c 7c 2s"
local FLUSH_LOSER, FULL_HOUSE_WINNER = "Ac Qc", "Kh 4d"
local BIG_RAISE = 400

local function roster(profile_id)
    local list = { { seat = 1, name = "Vos" } }
    for seat = 2, moods.SEATS do
        list[seat] = { seat = seat, name = "Bot " .. seat, profile_id = profile_id, difficulty = "normal" }
    end
    return list
end

-- opts: replace_busted, profile_id (default tilter), seed.
function moods.new_session(opts)
    opts = opts or {}
    local mode = assert(cash.config({ seats = moods.SEATS, small_blind = 5, big_blind = 10, starting_stack = 1000 }))
    mode.replace_busted = opts.replace_busted or false
    return assert(session.new(mode, roster(opts.profile_id or "tilter"), opts.seed or 1))
end

function moods.hand_of(s, holes, board, steps)
    local hand = harness.hand({
        stacks = { [1] = STACK, [2] = STACK, [3] = STACK },
        holes = holes,
        board = board,
        button = 1,
        config = { seats = s.mode.seats },
    })
    return session.with_hand(s, (harness.play(hand, steps)))
end

function moods.finish(s)
    return (assert(session.finish_hand(s, session.current_hand(s))))
end

function moods.folded_around(s)
    local holes = { [1] = "7c 2d", [2] = "8d 3h", [3] = "9s 4h" }
    return moods.finish(moods.hand_of(s, holes, "Ah Kd Qs Jc 6h", { "1 fold", "2 fold" }))
end

local function showdown_steps(raise_to)
    local steps = { "1 fold", "2 raise " .. raise_to, "3 call" }
    for _ = 1, 3 do
        steps[#steps + 1] = "2 check"
        steps[#steps + 1] = "3 check"
    end
    return steps
end

function moods.lost_big_pot(s)
    local holes = { [1] = "6c 2d", [2] = "As Ad", [3] = "7s 7h" }
    return moods.finish(moods.hand_of(s, holes, "Kc 7d 3h 9s 4c", showdown_steps(BIG_RAISE)))
end

function moods.beaten_with_a_flush(s, raise_to)
    local holes = { [1] = "8h 3d", [moods.VICTIM] = FLUSH_LOSER, [moods.WINNER] = FULL_HOUSE_WINNER }
    return moods.finish(moods.hand_of(s, holes, FLUSH_BOARD, showdown_steps(raise_to)))
end

-- Plays hands the victim folds until the mood is gone, and returns how many it took and the session.
function moods.hands_until_calm(s)
    for hands = 1, MAX_COOLING_HANDS do
        s = moods.folded_around(s)
        if session.mood(s, moods.VICTIM) == 0 then
            return hands, s
        end
    end
end

return moods
