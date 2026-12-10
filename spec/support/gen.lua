-- Seeded generators and the property runner for spec/properties. Every case gets its own generator
-- derived from a case number, so a failure prints the number and PROP_SEED=<n> replays exactly that case.
local cards = require("poker/core/cards")
local rng = require("poker/core/rng")

local gen = {}

gen.DEFAULT_CASES = 300

local SUIT_COUNT = 4
local MIN_SEATS, MAX_SEATS = 2, 6
local BIG_BLINDS = { 2, 10, 20, 50, 100, 400 }
local ANTE_DIVISOR = 5
local MAX_INSPECT_DEPTH = 4
local MAX_INSPECT_ITEMS = 24

-- Primitives -----------------------------------------------------------------------------------

function gen.rng(seed, label)
    return rng.derive(seed, label or "prop")
end

function gen.int(r, low, high)
    return low + r:next_int(high - low + 1) - 1
end

function gen.pick(r, list)
    return list[r:next_int(#list)]
end

function gen.chance(r, percent)
    return gen.int(r, 1, 100) <= percent
end

function gen.shuffle(r, list)
    return cards.shuffle(list, r)
end

-- Runner ---------------------------------------------------------------------------------------

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

function gen.inspect(value, depth)
    depth = depth or 0
    if type(value) == "string" then
        return string.format("%q", value)
    end
    if type(value) ~= "table" then
        return tostring(value)
    end
    if depth >= MAX_INSPECT_DEPTH then
        return "{...}"
    end
    local parts = {}
    for index, key in ipairs(sorted_keys(value)) do
        if index > MAX_INSPECT_ITEMS then
            parts[#parts + 1] = "..."
            break
        end
        parts[#parts + 1] = tostring(key) .. "=" .. gen.inspect(value[key], depth + 1)
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function error_text(err)
    if type(err) == "table" then
        return tostring(err.message or gen.inspect(err))
    end
    return tostring(err)
end

local function failure_message(name, seed, file, ctx, err)
    local case = ctx.case
    if type(case) == "function" then
        local ok, text = pcall(case)
        case = ok and text or "(case description failed: " .. tostring(text) .. ")"
    end
    return table.concat({
        "property failed: " .. name,
        "seed: " .. seed .. "  replay: PROP_SEED=" .. seed .. " busted " .. file,
        "case: " .. (type(case) == "string" and case or gen.inspect(case)),
        "error: " .. error_text(err),
    }, "\n")
end

local function handler(err)
    return { message = error_text(err), trace = debug.traceback("", 2) }
end

-- Runs fn(r, ctx) for the case numbers 1..cases, or only for PROP_SEED when it is set. Set ctx.case to
-- a value, or to a function that returns text, so a failure can print the input that broke it.
function gen.property(name, opts, fn)
    local cases = tonumber(os.getenv("PROP_CASES")) or opts.cases or gen.DEFAULT_CASES
    local forced = tonumber(os.getenv("PROP_SEED"))
    local file = debug.getinfo(2, "S").short_src
    for seed = forced or 1, forced or cases do
        local ctx = { seed = seed }
        local ok, err = xpcall(function()
            fn(gen.rng(seed, name), ctx)
        end, handler)
        if not ok then
            error(failure_message(name, seed, file, ctx, err.message) .. "\n" .. err.trace, 0)
        end
    end
end

-- Aborts fn with an error when it runs more than the given number of VM instructions, so a property
-- can detect an endless loop instead of hanging the suite.
function gen.with_budget(instructions, fn)
    local check_every = 10000
    local spent = 0
    debug.sethook(function()
        spent = spent + check_every
        if spent > instructions then
            error("instruction budget exceeded", 2)
        end
    end, "", check_every)
    local ok, result = pcall(fn)
    debug.sethook()
    return ok, result
end

-- A clock that moves one millisecond per read, so a time-boxed run stops on its sample cap and repeats.
function gen.stepping_clock()
    local now = 0
    return {
        now_ms = function()
            now = now + 1
            return now
        end,
    }
end

-- Cards ----------------------------------------------------------------------------------------

function gen.deck(r)
    return cards.shuffle(cards.deck(), r)
end

-- count distinct cards, none of them in the excluded list.
function gen.cards(r, count, excluded)
    local skip = {}
    for _, card in ipairs(excluded or {}) do
        skip[card] = true
    end
    local out = {}
    for _, card in ipairs(gen.deck(r)) do
        if #out == count then
            break
        end
        if not skip[card] then
            out[#out + 1] = card
        end
    end
    return out
end

function gen.hand(r, count)
    return gen.cards(r, count or 7)
end

function gen.board(r, count, excluded)
    return gen.cards(r, count or 5, excluded)
end

-- Hands that are biased towards the rare categories, because uniform draws seldom make a straight flush.
local THEMES = { "uniform", "flush", "straight", "straight_flush", "multiples" }
local ACE, WHEEL_HIGH = 12, 3
local STRAIGHT_LENGTH = 5

local function add_unique(out, used, card)
    if not used[card] then
        used[card] = true
        out[#out + 1] = card
    end
end

local function seed_run(r, out, used, same_suit)
    local high = gen.int(r, WHEEL_HIGH, ACE)
    local suit = gen.int(r, 0, SUIT_COUNT - 1)
    for offset = 0, STRAIGHT_LENGTH - 1 do
        local rank = high - offset < 0 and ACE or high - offset
        add_unique(out, used, cards.make(rank, same_suit and suit or gen.int(r, 0, SUIT_COUNT - 1)))
    end
end

local function seed_multiples(r, out, used)
    for _ = 1, gen.int(r, 1, 2) do
        local rank = gen.int(r, 0, ACE)
        for _, suit in ipairs(gen.shuffle(r, { 0, 1, 2, 3 })) do
            if gen.chance(r, 60) then
                add_unique(out, used, cards.make(rank, suit))
            end
        end
    end
end

function gen.themed_hand(r, size)
    local theme = gen.pick(r, THEMES)
    local out, used = {}, {}
    if theme == "flush" then
        local suit, wanted = gen.int(r, 0, SUIT_COUNT - 1), gen.int(r, 4, 6)
        for _, rank in ipairs(gen.shuffle(r, { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 })) do
            if #out < wanted then
                add_unique(out, used, cards.make(rank, suit))
            end
        end
    elseif theme == "straight" or theme == "straight_flush" then
        seed_run(r, out, used, theme == "straight_flush")
    elseif theme == "multiples" then
        seed_multiples(r, out, used)
    end
    for _, card in ipairs(gen.deck(r)) do
        if #out >= size then
            break
        end
        add_unique(out, used, card)
    end
    while #out > size do
        out[#out] = nil
    end
    return gen.shuffle(r, out), theme
end

function gen.card_text(list)
    local out = {}
    for i, card in ipairs(list) do
        out[i] = cards.format(card)
    end
    return table.concat(out, " ")
end

-- A random bijection of the four suits, as an array indexed from 0.
function gen.suit_permutation(r)
    local suits = gen.shuffle(r, { 0, 1, 2, 3 })
    local map = {}
    for suit = 0, SUIT_COUNT - 1 do
        map[suit] = suits[suit + 1]
    end
    return map
end

function gen.permute_suits(map, list)
    local out = {}
    for i, card in ipairs(list) do
        out[i] = cards.make(cards.rank(card), map[cards.suit(card)])
    end
    return out
end

-- Blinds and stacks ----------------------------------------------------------------------------

function gen.blind_level(r)
    local big = gen.pick(r, BIG_BLINDS)
    return {
        small_blind = math.max(1, math.floor(big / 2)),
        big_blind = big,
        ante = gen.pick(r, { 0, 0, 1, math.floor(big / ANTE_DIVISOR) }),
    }
end

-- A mix of short stacks, standard stacks and deep stacks, so side pots show up in most hands.
function gen.stack(r, big_blind)
    local kind = r:next_int(5)
    if kind == 1 then
        return gen.int(r, 1, 3 * big_blind)
    end
    if kind == 2 then
        return 100 * big_blind
    end
    if kind == 3 then
        return gen.int(r, 3 * big_blind, 20 * big_blind)
    end
    return gen.int(r, 1, 150 * big_blind)
end

function gen.stacks(r, count, big_blind)
    local out = {}
    for i = 1, count do
        out[i] = gen.stack(r, big_blind)
    end
    return out
end

-- Hands -----------------------------------------------------------------------------------------

local function chosen_seats(r, table_size, count)
    local seats = {}
    for seat = 1, table_size do
        seats[seat] = seat
    end
    local mixed = gen.shuffle(r, seats)
    local out = { unpack(mixed, 1, count) }
    table.sort(out)
    return out
end

-- Players in a group hold the same two ranks in different suits, so their hands tie unless a flush
-- breaks it, which makes split pots and odd chips common.
local TWIN_SUITS = { { 0, 1 }, { 2, 3 }, { 1, 0 }, { 3, 2 } }
local RANK_COUNT = 13

local function twin_deck(r, players)
    local front, used, ranks = {}, {}, gen.shuffle(r, { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 })
    for player = 1, players do
        local group, slot = math.ceil(player / #TWIN_SUITS), (player - 1) % #TWIN_SUITS + 1
        local a, b = ranks[(group * 2 - 2) % RANK_COUNT + 1], ranks[(group * 2 - 1) % RANK_COUNT + 1]
        for _, card in ipairs({ cards.make(a, TWIN_SUITS[slot][1]), cards.make(b, TWIN_SUITS[slot][2]) }) do
            used[card] = true
            front[#front + 1] = card
        end
    end
    for _, card in ipairs(gen.deck(r)) do
        if not used[card] then
            front[#front + 1] = card
        end
    end
    return front
end

function gen.scenario(r)
    local table_size = gen.int(r, MIN_SEATS, MAX_SEATS)
    local level = gen.blind_level(r)
    local config = {
        seats = table_size, small_blind = level.small_blind, big_blind = level.big_blind, ante = level.ante,
        rake = gen.chance(r, 30) and { percent = gen.int(r, 1, 10), cap = gen.int(r, 1, 300) } or nil,
    }
    local seat_stacks = {}
    for _, seat in ipairs(chosen_seats(r, table_size, gen.int(r, MIN_SEATS, table_size))) do
        seat_stacks[#seat_stacks + 1] = { seat = seat, stack = gen.stack(r, level.big_blind) }
    end
    local deck = gen.chance(r, 40) and twin_deck(r, #seat_stacks) or gen.deck(r)
    return { config = config, seat_stacks = seat_stacks, button = gen.pick(r, seat_stacks).seat, deck = deck }
end

function gen.total_stacks(scenario)
    local sum = 0
    for _, entry in ipairs(scenario.seat_stacks) do
        sum = sum + entry.stack
    end
    return sum
end

local function sized(r, range)
    local roll = r:next_int(8)
    if roll <= 3 then
        return range.min
    end
    if roll <= 5 then
        return gen.int(r, range.min, math.min(range.max, 4 * range.min))
    end
    return roll == 8 and range.max or gen.int(r, range.min, range.max)
end

-- Picks one of the actions that actions.legal allows, leaning towards aggression so pots grow.
function gen.legal_action(legal, r)
    local options = {}
    local function add(weight, action)
        for _ = 1, weight do
            options[#options + 1] = action
        end
    end
    add(legal.check and 1 or 2, { type = "fold" })
    add(legal.check and 6 or 0, { type = "check" })
    add(legal.call and 7 or 0, { type = "call" })
    add(legal.bet and 4 or 0, legal.bet and { type = "bet", amount = sized(r, legal.bet) })
    add(legal.raise and 4 or 0, legal.raise and { type = "raise", amount = sized(r, legal.raise) })
    add(legal.all_in and 2 or 0, { type = "all_in" })
    return gen.pick(r, options)
end

-- Plays a hand to the end with legal actions only. Returns the final state, every event and the
-- list of { seat, action } moves, which replays the hand on the same start state.
function gen.play_hand(st, r, on_step)
    local reducer = require("poker/core/engine/reducer")
    local actions = require("poker/core/engine/actions")
    local events, trace = {}, {}
    local guard = 0
    while not reducer.is_over(st) do
        guard = guard + 1
        assert(guard < 1000, "a hand did not end")
        local legal = actions.legal(st)
        if on_step then
            on_step(st, legal)
        end
        local action = gen.legal_action(legal, r)
        local seat = st.to_act
        local new_events
        st, new_events = reducer.apply(st, seat, action)
        assert(st, "a legal action was rejected: " .. gen.inspect(action))
        trace[#trace + 1] = { seat = seat, action = action }
        for _, event in ipairs(new_events) do
            events[#events + 1] = event
        end
    end
    return st, events, trace
end

function gen.new_hand(scenario, number)
    local state = require("poker/core/engine/state")
    return state.new_hand(scenario.config, scenario.seat_stacks, scenario.button, scenario.deck, number or 1)
end

-- Tables and careers ----------------------------------------------------------------------------

local HERO = 1

local function replace_bots(table_sim, r)
    local session = require("poker/core/engine/session")
    local career = require("poker/career/career")
    for _, entry in ipairs(table_sim.session.seats) do
        if entry.status == "open" then
            local info, stack = career.replace_busted(table_sim.career, table_sim.session, table_sim.venue.id, r)
            if not info then
                return false
            end
            table_sim.session = assert(session.seat(table_sim.session, info, stack))
        end
    end
    return true
end

local function bot_count(session)
    local n = 0
    for seat, entry in ipairs(session.seats) do
        n = n + ((seat ~= HERO and entry.status == "active") and 1 or 0)
    end
    return n
end

-- A real table for a career that is seated at a venue. Each step plays one whole hand with random
-- legal actions for every seat and returns the hand record the career consumes.
function gen.table_sim(r, seated_career, venue, seed)
    local session = require("poker/core/engine/session")
    local career = require("poker/career/career")
    local mode, roster = career.build_table(seated_career, venue.id, gen.rng(seed, "table"))
    assert(mode, roster and roster.code)
    local sim = { career = seated_career, venue = venue, hands = 0, over = false, id_base = 0 }
    sim.session = assert(session.new(mode, roster, seed))
    function sim:hero_chips()
        return self.session.seats[HERO].stack
    end
    function sim:step()
        local hand_record = require("poker/stats/hand_record")
        local reducer = require("poker/core/engine/reducer")
        if venue.kind == "cash" and not replace_bots(self, r) and bot_count(self.session) == 0 then
            self.over = true
            return nil
        end
        local started, hand = assert(session.start_hand(self.session))
        local final = gen.play_hand(hand, r)
        assert(reducer.is_over(final))
        local finished, events = assert(session.finish_hand(started, final))
        local roster_info = {}
        for seat, entry in ipairs(started.seats) do
            roster_info[#roster_info + 1] = entry.info and { seat = seat, name = entry.info.name,
                character_id = entry.info.character_id } or nil
        end
        self.session, self.hands = finished, self.hands + 1
        local record = hand_record.build(self.hands, final, venue.kind, roster_info, { venue_id = venue.id, day = 1 })
        self.over = finished.over or finished.seats[HERO].status ~= "active" or #finished.seats == 0
        return record, events
    end
    return sim
end

function gen.hand_records(r, count)
    local hand_record = require("poker/stats/hand_record")
    local out = {}
    for id = 1, count do
        local scenario = gen.scenario(r)
        local final = gen.play_hand(gen.new_hand(scenario, id), r)
        local roster = {}
        for _, entry in ipairs(scenario.seat_stacks) do
            roster[#roster + 1] = { seat = entry.seat, name = "Seat " .. entry.seat,
                character_id = "ch_" .. entry.seat }
        end
        out[id] = hand_record.build(id, final, "cash", roster, { venue_id = "home_game", day = gen.int(r, 1, 30) })
    end
    return out
end

-- Starts a career that is sometimes rich, sometimes poor and sometimes poor with a backer waiting.
function gen.start_career(r, seed)
    local career = require("poker/career/career")
    local progress = require("poker/career/progress")
    local staking = require("poker/career/staking")
    local state = require("poker/career/state")
    local library = require("poker/ai/library")
    local current = career.new(seed, gen.int(r, 1, 999))
    local kind = r:next_int(4)
    if kind == 1 then
        local backer = library.for_venue("home_game")[1].id
        return (progress.refresh(state.with(current, {
            bankroll = gen.int(r, 0, 900), reputation = staking.MIN_REPUTATION,
            met = { [backer] = { hands = staking.MIN_HANDS_TOGETHER, net = 0 } },
        })))
    end
    local bankroll = kind == 2 and gen.int(r, 1000, 6000) or gen.int(r, 6000, 400000)
    return (progress.refresh(state.with(current, { bankroll = bankroll, day = gen.int(r, 1, 60) })))
end

local function garbage_amount(r)
    return gen.pick(r, { -1, 0, 0.5, 1 / 0, -1 / 0, 0 / 0, "2500", false, 1e18, 999 })
end

local function sit_amount(r, venue, current)
    if gen.chance(r, 25) then
        return garbage_amount(r)
    end
    local amount = gen.int(r, venue.buy_in.min, venue.buy_in.max)
    if gen.chance(r, 40) then
        amount = math.min(amount, math.max(venue.buy_in.min, current.bankroll))
    end
    return amount
end

local OPS = { "sit", "sit", "play", "play", "play", "leave", "rest", "idle_leave" }

-- Runs a random sequence of career operations. on_step receives { kind, before, after, ... } after
-- each one, and the walk returns the final career.
function gen.career_walk(r, seed, steps, on_step)
    local career = require("poker/career/career")
    local venues = require("poker/career/venues")
    local staking = require("poker/career/staking")
    local current, sim = gen.start_career(r, seed), nil
    local function emit(step)
        step.after = step.after or current
        on_step(step)
    end
    local function settle_over(kind)
        local before = current
        local checked = career.check_over(current)
        if checked ~= current then
            current = checked
            emit({ kind = "check_over", before = before, after = current, cause = kind })
        end
        if staking.is_offered(current) then
            before = current
            current = gen.chance(r, 60) and career.accept_stake(current) or select(1, career.decline_stake(current))
            emit({ kind = "stake_answer", before = before, after = current })
        end
    end
    for step = 1, steps do
        local kind, before = gen.pick(r, OPS), current
        if kind == "sit" then
            local venue = gen.pick(r, venues.all())
            local amount = sit_amount(r, venue, current)
            local sat, err = career.sit(current, venue.id, amount)
            if sat then
                current = sat
                sim = gen.table_sim(r, current, venue, seed * 1000 + step)
            end
            emit({ kind = "sit", before = before, after = current, venue = venue, amount = amount, err = err })
        elseif kind == "play" and sim then
            local record, events = sim:step()
            if record then
                local updated = career.record_hand(current, record, events)
                current = updated
                emit({ kind = "record", before = before, after = current, sim = sim, events = events })
                sim = current.seated and sim or nil
            end
            if sim and sim.over then
                kind = "leave"
            end
        elseif kind == "rest" then
            current = career.rest(current)
            emit({ kind = "rest", before = before, after = current })
        elseif kind == "idle_leave" then
            local venue = gen.pick(r, venues.all())
            current = career.leave(current, venue.id, gen.int(r, 0, 1000000), gen.int(r, 0, 50))
            emit({ kind = "idle_leave", before = before, after = current, venue = venue })
        end
        if kind == "leave" and sim then
            current = career.leave(current, sim.venue.id, sim:hero_chips(), sim.hands)
            emit({ kind = "leave", before = before, after = current, sim = sim, chips = sim:hero_chips() })
            sim = nil
            settle_over("leave")
        end
    end
    return current
end

-- Random save documents built from real careers, for the persistence properties.
function gen.career_doc(r, seed)
    local current = gen.career_walk(r, seed, gen.int(r, 0, 6), function() end)
    return { career = current, runs = gen.int(r, 0, 40) }
end

return gen
