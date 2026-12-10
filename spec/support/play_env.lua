-- Builds a whole game on the real modules with a text-file backend, a stepping clock and scripted players.
local clock = require("poker/core/clock")
local game = require("poker/play/game")
local memory_storage = require("support/memory_storage")
local rng = require("poker/core/rng")
local staking = require("poker/career/staking")
local state = require("poker/career/state")
local venues = require("poker/career/venues")

local play_env = {}

local CAREER_SEED = 4242
local TEST_BUDGETS = { bot_ms = 8, advise_ms = 10, review_ms = 10 }
local HERO = 1
local BACKER_REPUTATION, BACKER_HANDS = 20, 30
local MAX_HANDS_GUARD = 400
local MIXED_ROLLS = 10
local BIG_CALL_SHARE = 0.35
local STUBBORN_ROLL = 9

play_env.stepping_clock = clock.stepping

-- What a bot turn needs: a clock that moves one step per read, so a run ends after the same number of reads.
function play_env.bot_deps()
    return { clock = clock.stepping() }
end

function play_env.deps(backend, overrides)
    local deps = {
        storage = backend, clock = play_env.stepping_clock(), budgets = TEST_BUDGETS,
        seed = function() return CAREER_SEED end,
    }
    for key, value in pairs(overrides or {}) do
        deps[key] = value
    end
    return deps
end

function play_env.new_game(backend, overrides)
    return game.new(play_env.deps(backend, overrides))
end

-- A saved career with the given bankroll, ready to be loaded by a new game. open_all unlocks every venue
-- and day picks the day of the career, which decides which tournaments run.
local function saved_career(bankroll, open_all, day)
    local saved = state.new(CAREER_SEED)
    saved.day = day or saved.day
    saved.bankroll, saved.peak_bankroll = bankroll, math.max(bankroll, saved.peak_bankroll)
    for _, venue in ipairs(venues.all()) do
        saved.unlocked_venues[venue.id] = open_all or venue.unlock_bankroll == 0
    end
    return saved
end

local function store(saved)
    local backend = memory_storage.new()
    assert(backend.save("career", { version = state.VERSION, career = saved, runs = 0 }))
    return backend
end

function play_env.backend(bankroll, open_all, day)
    return store(saved_career(bankroll, open_all, day))
end

-- A career that cannot pay any table but has a name and a friend who offers to pay a tournament entry.
function play_env.offered_backend(backer)
    local saved = saved_career(0)
    saved.reputation, saved.met = BACKER_REPUTATION, { [backer] = { hands = BACKER_HANDS, net = 0 } }
    saved.stake = assert(staking.offer(saved))
    return store(saved)
end

function play_env.rich_backend(bankroll, day)
    return play_env.backend(bankroll, true, day)
end

local function raise_or_bet(legal)
    local sized = legal.raise or legal.bet
    return { type = legal.raise and "raise" or "bet", amount = sized.min }
end

local function mixed(legal, generator)
    local roll = generator:next_int(MIXED_ROLLS)
    local sized = legal.raise or legal.bet
    if legal.check then
        return (roll <= 2 and sized) and raise_or_bet(legal) or { type = "check" }
    end
    local too_big = legal.call and legal.all_in and legal.call / legal.all_in > BIG_CALL_SHARE
    if roll == 1 or (too_big and roll < STUBBORN_ROLL) then
        return { type = "fold" }
    end
    if roll <= 3 and sized then
        return raise_or_bet(legal)
    end
    return { type = legal.call and "call" or "fold" }
end

local function policy_over(generator, style)
    return {
        choose = function(legal)
            if style == "shove" and legal.all_in then
                return { type = "all_in" }
            end
            return mixed(legal, generator)
        end,
        fork = function()
            return policy_over(rng.restore(generator:snapshot()), style)
        end,
    }
end

-- A scripted player with its own generator, so a spec can replay or fork it exactly.
function play_env.policy(seed, style)
    return policy_over(rng.new(seed), style)
end

function play_env.play_hand(run, policy)
    run:advance()
    local guard = MAX_HANDS_GUARD
    while not run:hand_finished() and guard > 0 do
        guard = guard - 1
        local events, err, moved = run:human_act(policy.choose(run:legal()))
        assert(events or moved, err and err.code)
        run:advance()
    end
    assert(run:hand_finished(), "the hand did not end")
end

-- Plays hand after hand until the table is over, so a spec can see how a whole session ends.
function play_env.play_out(run, policy)
    while not run:is_over() do
        play_env.play_hand(run, policy)
        if not run:is_over() then assert(run:next_hand()) end
    end
end

-- Checks when it can and folds otherwise, so it never risks a chip beyond the blinds.
play_env.cautious = {
    choose = function(legal) return { type = legal.check and "check" or "fold" } end,
}

function play_env.hero_stack(run)
    return run.session.seats[HERO].stack
end

return play_env
