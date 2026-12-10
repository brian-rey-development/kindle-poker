local cards = require("poker/core/cards")
local rng = require("poker/core/rng")
local state = require("poker/core/engine/state")
local mood = require("poker/core/engine/mood")
local reducer = require("poker/core/engine/reducer")

local session = {}

local VERSION = 1
local HUMAN_SEAT = 1
local MIN_PLAYERS = 2
local RNG_LABELS = { "deal", "bots", "coach" }
local RNG_WORDS = 4
local CLEAR = {}

local function failure(code, detail)
    return nil, { code = code, detail = detail }
end

local function deep_copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in pairs(value) do
        out[k] = deep_copy(v)
    end
    return out
end

local function update(s, changes)
    local out = {}
    for k, v in pairs(s) do
        out[k] = v
    end
    for k, v in pairs(changes) do
        if v == CLEAR then
            out[k] = nil
        else
            out[k] = v
        end
    end
    return out
end

local function update_seat(s, seat, changes)
    local seats = state.slice(s.seats, 1)
    seats[seat] = update(s.seats[seat], changes)
    return update(s, { seats = seats })
end

local function count_status(s, status)
    local n = 0
    for _, entry in ipairs(s.seats) do
        if entry.status == status then
            n = n + 1
        end
    end
    return n
end

local function next_active_seat(s, seat)
    local n = #s.seats
    for step = 1, n do
        local candidate = (seat - 1 + step) % n + 1
        if s.seats[candidate].status == "active" then
            return candidate
        end
    end
end

local function roster_error(mode, roster)
    if type(mode) ~= "table" or type(roster) ~= "table" or #roster < MIN_PLAYERS then
        return { code = "invalid_roster" }
    end
    local taken = {}
    for _, info in ipairs(roster) do
        if taken[info.seat] or info.seat < 1 or info.seat > mode.seats then
            return { code = "invalid_roster", detail = info.seat }
        end
        taken[info.seat] = true
    end
end

local function build_seats(mode, roster)
    local seats = {}
    for seat = 1, mode.seats do
        seats[seat] = { seat = seat, stack = 0, status = "open" }
    end
    for _, info in ipairs(roster) do
        seats[info.seat] = {
            seat = info.seat,
            info = deep_copy(info),
            stack = mode.starting_stack,
            status = "active",
        }
    end
    return seats
end

local function store_rng(rngs, label, generator)
    local out = {}
    for k, v in pairs(rngs) do
        out[k] = v
    end
    out[label] = generator:snapshot()
    return out
end

local function seeded_rngs(seed)
    local rngs = {}
    for _, label in ipairs(RNG_LABELS) do
        rngs[label] = rng.derive(seed, label):snapshot()
    end
    return rngs
end

local function fresh_session(mode, roster, rngs, previous_button)
    return {
        version = VERSION,
        mode = deep_copy(mode),
        seats = build_seats(mode, roster),
        button = previous_button,
        hand_number = 0,
        level = 1,
        hands_in_level = 0,
        rngs = rngs,
        moods = {},
        over = false,
    }
end

function session.new(mode, roster, seed)
    local err = roster_error(mode, roster)
    if err then
        return nil, err
    end
    local rngs = seeded_rngs(seed)
    local deal = rng.restore(rngs.deal)
    local previous_button = deal:next_int(mode.seats)
    return fresh_session(mode, roster, store_rng(rngs, "deal", deal), previous_button)
end

function session.rng(s, label)
    return rng.restore(s.rngs[label])
end

function session.with_rng(s, label, generator)
    return update(s, { rngs = store_rng(s.rngs, label, generator) })
end

-- How hot a seat is from 0 to 1, which the driver hands to the profiles module.
function session.mood(s, seat)
    return mood.heat(s.moods, seat)
end

function session.current_hand(s)
    return s.hand
end

function session.with_hand(s, st)
    return update(s, { hand = st })
end

local function table_config(s)
    local level = s.mode.levels[s.level]
    return {
        seats = s.mode.seats,
        small_blind = level.small_blind,
        big_blind = level.big_blind,
        ante = level.ante,
        rake = s.mode.rake,
    }
end

local function seat_stacks(s)
    local out = {}
    for _, entry in ipairs(s.seats) do
        if entry.status == "active" then
            out[#out + 1] = { seat = entry.seat, stack = entry.stack }
        end
    end
    return out
end

local function start_error(s)
    if s.over then
        return { code = "game_over" }
    end
    if s.hand then
        return { code = "hand_in_progress" }
    end
    if s.seats[HUMAN_SEAT].status ~= "active" then
        return { code = "human_out" }
    end
    if count_status(s, "active") < MIN_PLAYERS then
        return { code = "not_enough_players" }
    end
end

function session.start_hand(s)
    local err = start_error(s)
    if err then
        return nil, err
    end
    local deal = rng.restore(s.rngs.deal)
    local button = next_active_seat(s, s.button)
    local deck = cards.shuffle(cards.deck(), deal)
    local number = s.hand_number + 1
    local hand, events = state.new_hand(table_config(s), seat_stacks(s), button, deck, number)
    local next_session = update(s, {
        hand = hand,
        button = button,
        hand_number = number,
        rngs = store_rng(s.rngs, "deal", deal),
    })
    return next_session, hand, events
end

local function started_stack(hand, seat)
    return hand.log[1].stacks[seat]
end

-- Worst finish first: smaller starting stack, then the higher seat number.
local function played_in(hand, seat)
    return hand.players[seat].status ~= "out"
end

local function busted_seats(s, hand)
    local busted = {}
    for seat in ipairs(s.seats) do
        if played_in(hand, seat) and hand.players[seat].stack == 0 then
            busted[#busted + 1] = seat
        end
    end
    table.sort(busted, function(a, b)
        local sa, sb = started_stack(hand, a), started_stack(hand, b)
        if sa ~= sb then
            return sa < sb
        end
        return a > b
    end)
    return busted
end

local function copy_stacks(s, hand)
    local seats = state.slice(s.seats, 1)
    for seat, entry in ipairs(seats) do
        if played_in(hand, seat) then
            seats[seat] = update(entry, { stack = hand.players[seat].stack })
        end
    end
    return update(s, { seats = seats })
end

local function replaces_bot(s, seat)
    return s.mode.replace_busted and seat ~= HUMAN_SEAT
end

local function without_mood(s, seat)
    local moods = {}
    for other, heat in pairs(s.moods) do
        moods[other] = other ~= seat and heat or nil
    end
    return update(s, { moods = moods })
end

local function eliminate(s, events, seat, placement)
    events[#events + 1] = { type = "eliminated", seat = seat, placement = placement }
    s = without_mood(s, seat)
    if not replaces_bot(s, seat) then
        return update_seat(s, seat, { stack = 0, status = "out" })
    end
    events[#events + 1] = { type = "seat_opened", seat = seat }
    return update_seat(s, seat, { stack = 0, status = "open", info = CLEAR })
end

local function eliminate_all(s, busted, events, elsewhere)
    local alive = count_status(s, "active") + elsewhere
    local placements = {}
    for i, seat in ipairs(busted) do
        local placement = s.mode.kind == "tournament" and alive - i + 1 or nil
        placements[seat] = placement
        s = eliminate(s, events, seat, placement)
    end
    return s, placements
end

local function advance_level(s, events)
    local levels = s.mode.levels
    local hands_played = s.hands_in_level + 1
    if s.level >= #levels or hands_played < levels[s.level].hands then
        return update(s, { hands_in_level = hands_played })
    end
    local level = levels[s.level + 1]
    events[#events + 1] = {
        type = "level_up",
        level = s.level + 1,
        small_blind = level.small_blind,
        big_blind = level.big_blind,
        ante = level.ante,
    }
    return update(s, { level = s.level + 1, hands_in_level = 0 })
end

local function sole_survivor(s)
    for _, entry in ipairs(s.seats) do
        if entry.status == "active" then
            return entry.seat
        end
    end
end

local function last_standing(s, alive, elsewhere)
    local ends_without_refills = s.mode.kind == "tournament" or not s.mode.replace_busted
    return alive == 1 and elsewhere == 0 and ends_without_refills
end

local function game_result(s, placements, elsewhere)
    local human, alive = s.seats[HUMAN_SEAT], count_status(s, "active")
    if human.status == "out" and not s.mode.rebuy then
        local decided = alive == 1 and elsewhere == 0
        return { placement = placements[HUMAN_SEAT], winner_seat = decided and sole_survivor(s) or nil }
    end
    if human.status == "active" and last_standing(s, alive, elsewhere) then
        return { placement = s.mode.kind == "tournament" and 1 or nil, winner_seat = HUMAN_SEAT }
    end
end

local function conclude(s, placements, events, elsewhere)
    local result = game_result(s, placements, elsewhere)
    if not result then
        return s
    end
    events[#events + 1] = { type = "game_over", placement = result.placement, winner_seat = result.winner_seat }
    return update(s, { over = true })
end

-- opts.elsewhere counts the players of a tournament who are not at this table, so the placements and
-- the end of the game follow the whole field.
function session.finish_hand(s, hand, opts)
    if not reducer.is_over(hand) then
        return failure("hand_not_over")
    end
    local events, elsewhere = {}, opts and opts.elsewhere or 0
    local cooled = update(copy_stacks(s, hand), { moods = mood.after_hand(s.moods, hand) })
    local settled, placements = eliminate_all(cooled, busted_seats(s, hand), events, elsewhere)
    settled = conclude(advance_level(settled, events), placements, events, elsewhere)
    return update(settled, { hand = CLEAR }), events
end

function session.rebuy(s, seat)
    if s.over then
        return failure("game_over")
    end
    if not s.mode.rebuy then
        return failure("rebuy_disabled")
    end
    local entry = s.seats[seat]
    if not entry or entry.status ~= "out" then
        return failure("not_busted", seat)
    end
    local amount = s.mode.starting_stack
    return update_seat(s, seat, { stack = amount, status = "active" }),
        { { type = "rebought", seat = seat, amount = amount } }
end

function session.seat(s, seat_info, stack)
    local entry = s.seats[seat_info.seat]
    if not entry or entry.status ~= "open" then
        return failure("seat_not_open", seat_info.seat)
    end
    if type(stack) ~= "number" or stack < 1 or stack ~= math.floor(stack) then
        return failure("invalid_stack", stack)
    end
    local info = deep_copy(seat_info)
    return update_seat(without_mood(s, seat_info.seat), seat_info.seat,
        { info = info, stack = stack, status = "active" }),
        { { type = "seated", seat = seat_info.seat, seat_info = info, stack = stack } }
end

function session.snapshot(s)
    return deep_copy(s)
end

local function valid_rngs(rngs)
    if type(rngs) ~= "table" then
        return false
    end
    for _, label in ipairs(RNG_LABELS) do
        if type(rngs[label]) ~= "table" or #rngs[label] ~= RNG_WORDS then
            return false
        end
    end
    return true
end

local function valid_moods(moods)
    if moods == nil then
        return true
    end
    if type(moods) ~= "table" then
        return false
    end
    for seat, heat in pairs(moods) do
        if type(seat) ~= "number" or type(heat) ~= "number" or heat < 0 or heat > 1 then
            return false
        end
    end
    return true
end

-- Snapshots written before moods existed carry none, which reads as every seat being calm.
function session.restore(t)
    local valid = type(t) == "table" and t.version == VERSION and type(t.mode) == "table"
        and type(t.seats) == "table" and #t.seats == t.mode.seats and valid_rngs(t.rngs)
        and valid_moods(t.moods)
    if not valid then
        return failure("invalid_snapshot")
    end
    local restored = deep_copy(t)
    restored.moods = restored.moods or {}
    return restored
end

return session
