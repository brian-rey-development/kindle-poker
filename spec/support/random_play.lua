-- Test support for the engine: an evaluator stand-in, random scenarios and a random legal-action driver.
local cards = require("poker/core/cards")
local actions = require("poker/core/engine/actions")
local reducer = require("poker/core/engine/reducer")
local session = require("poker/core/engine/session")

local random_play = {}

local MIN_SEATS, MAX_SEATS = 2, 6
local BIG_BLINDS = { 2, 10, 50, 100 }
local RAKE = { percent = 5, cap = 300 }

local function evaluator_adapter()
    local reference = require("support/reference_evaluator")
    local memo, evaluator = {}, {}
    function evaluator.evaluate(hand)
        return reference.evaluate(hand)
    end
    function evaluator.evaluate7(...)
        local hand = { ... }
        local key = table.concat(hand, ",")
        memo[key] = memo[key] or reference.evaluate(hand)
        return memo[key]
    end
    return evaluator
end

-- Uses the real evaluator once the other lane ships it and the reference one until then.
function random_play.install_evaluator()
    local ok, err = pcall(require, "poker/core/evaluator")
    if ok then
        return
    end
    assert(tostring(err):find("not found", 1, true), err)
    package.preload["poker/core/evaluator"] = evaluator_adapter
end

local function pick(rng, list)
    return list[rng:next_int(#list)]
end

local function random_between(rng, low, high)
    return low + rng:next_int(high - low + 1) - 1
end

local function random_stack(rng, big_blind)
    local kind = rng:next_int(4)
    if kind == 1 then
        return 100 * big_blind
    end
    if kind == 2 then
        return random_between(rng, 1, 3 * big_blind)
    end
    return random_between(rng, 1, 150 * big_blind)
end

local function random_seats(rng, table_size, count)
    local seats = {}
    for seat = 1, table_size do
        seats[seat] = seat
    end
    for i = table_size, 2, -1 do
        local j = rng:next_int(i)
        seats[i], seats[j] = seats[j], seats[i]
    end
    local chosen = { unpack(seats, 1, count) }
    table.sort(chosen)
    return chosen
end

local function random_config(rng, table_size)
    local big_blind = pick(rng, BIG_BLINDS)
    return {
        seats = table_size,
        small_blind = math.max(1, math.floor(big_blind / 2)),
        big_blind = big_blind,
        ante = pick(rng, { 0, 0, 1, math.floor(big_blind / 5) }),
        rake = rng:next_int(3) == 1 and RAKE or nil,
    }
end

function random_play.scenario(rng)
    local table_size = random_between(rng, MIN_SEATS, MAX_SEATS)
    local config = random_config(rng, table_size)
    local seat_stacks = {}
    for _, seat in ipairs(random_seats(rng, table_size, random_between(rng, MIN_SEATS, table_size))) do
        seat_stacks[#seat_stacks + 1] = { seat = seat, stack = random_stack(rng, config.big_blind) }
    end
    return {
        config = config,
        seat_stacks = seat_stacks,
        button = pick(rng, seat_stacks).seat,
        deck = cards.shuffle(cards.deck(), rng),
    }
end

local function amount_in(range, rng)
    local roll = rng:next_int(8)
    if roll <= 3 then
        return range.min
    end
    if roll <= 6 then
        return random_between(rng, range.min, math.min(range.max, 4 * range.min))
    end
    return roll == 7 and random_between(rng, range.min, range.max) or range.max
end

-- Every action it returns is legal, so the engine has to accept all of them.
function random_play.random_action(legal, rng)
    local options = {}
    local function add(weight, action)
        for _ = 1, weight do
            options[#options + 1] = action
        end
    end
    add(legal.check and 1 or 2, { type = "fold" })
    add(legal.check and 8 or 0, { type = "check" })
    add(legal.call and 8 or 0, { type = "call" })
    add(legal.bet and 3 or 0, legal.bet and { type = "bet", amount = amount_in(legal.bet, rng) })
    add(legal.raise and 3 or 0, legal.raise and { type = "raise", amount = amount_in(legal.raise, rng) })
    add(legal.all_in and 1 or 0, { type = "all_in" })
    return pick(rng, options)
end

local function bad_amounts(range)
    return { range.min - 1, range.max + 1, range.min + 0.5, "100", 0 / 0, -range.min }
end

local function kind_attempts(legal)
    local list = {}
    for _, kind in ipairs({ "check", "call", "all_in" }) do
        if not legal[kind] then
            list[#list + 1] = { type = kind }
        end
    end
    for _, kind in ipairs({ "bet", "raise" }) do
        list[#list + 1] = { type = kind }
        for _, amount in ipairs(bad_amounts(legal[kind] or { min = 10, max = 20 })) do
            list[#list + 1] = { type = kind, amount = amount }
        end
    end
    return list
end

function random_play.illegal_actions(st, legal)
    local seat = st.to_act
    local list = {
        { seat = seat % #st.players + 1, action = { type = "fold" } },
        { seat = seat, action = { type = "dance" } },
        { seat = seat, action = nil },
    }
    for _, action in ipairs(kind_attempts(legal)) do
        list[#list + 1] = { seat = seat, action = action }
    end
    return list
end

function random_play.chips_on_table(st)
    local sum = 0
    for _, p in ipairs(st.players) do
        sum = sum + p.stack + p.total_committed
    end
    return sum
end

function random_play.sum_stacks(st)
    local sum = 0
    for _, p in ipairs(st.players) do
        sum = sum + p.stack
    end
    return sum
end

function random_play.play_hand(st, rng, on_step)
    local events = {}
    while not reducer.is_over(st) do
        local legal = actions.legal(st)
        if on_step then
            on_step(st, legal)
        end
        local new_events
        st, new_events = reducer.apply(st, st.to_act, random_play.random_action(legal, rng))
        assert(st, "a legal action was rejected")
        for _, event in ipairs(new_events) do
            events[#events + 1] = event
        end
    end
    return st, events
end

local function new_bot_info(seat)
    return { seat = seat, name = "Bot " .. seat, profile_id = "tag", character_id = "ch_" .. seat }
end

local function open_seat(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == "open" then
            return entry.seat
        end
    end
end

local function drive_hand(s, rng)
    local hand = session.current_hand(s)
    if reducer.is_over(hand) then
        return session.finish_hand(s, hand)
    end
    local next_hand, events = reducer.apply(hand, hand.to_act, random_play.random_action(actions.legal(hand), rng))
    assert(next_hand, "a legal action was rejected")
    return session.with_hand(s, next_hand), events
end

local function drive_table(s)
    local seat = open_seat(s)
    if seat then
        return session.seat(s, new_bot_info(seat), s.mode.starting_stack)
    end
    local human = s.seats[1]
    if human.status == "out" then
        return session.rebuy(s, 1)
    end
    local next_session, _, events = session.start_hand(s)
    return next_session, events
end

-- One atomic step of a whole session: seat, rebuy, start a hand, play one action or finish the hand.
-- The returned flag is true when the session is over.
function random_play.step(s, rng)
    if s.over then
        return s, {}, true
    end
    if session.current_hand(s) then
        local next_session, events = drive_hand(s, rng)
        return next_session, events, next_session.over
    end
    local next_session, events = drive_table(s)
    assert(next_session, "the session could not continue")
    return next_session, events, false
end

return random_play
