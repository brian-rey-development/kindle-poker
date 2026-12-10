package.path = "poker.koplugin/?.lua;" .. package.path

local action_kinds = require("poker/core/engine/action_kinds")
local cards = require("poker/core/cards")
local cash = require("poker/modes/cash")
local clock = require("poker/core/clock")
local driver = require("poker/play/driver")
local event_types = require("poker/core/engine/event_types")
local library = require("poker/ai/library")
local profiles = require("poker/ai/profiles")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")
local statuses = require("poker/core/engine/statuses")

local DEFAULT_HANDS = 20000
local SEATS = 6
local SEED = 20261209
local BUDGET_MS = 8
local PERCENT = 100
local HANDS_PER_REPORT_UNIT = 100
local TABLE_HANDS = 60
local STARTING_STACK = 5000
local SMALL_BLIND, BIG_BLIND = 25, 50
local TILTED_HEAT = 0.5
local DEFAULT_LEVEL = "normal"
local DEFAULT_DUEL = "tag/hard,station/easy"
local SPLIT_BY_MOOD = { tilter = true }
local DUEL_SIDES = 2

local USAGE = "usage: luajit tools/simulate.lua [hands] [--base] [--level easy|normal|hard]"
    .. " [--duel [profile/level,profile/level]] [--seed N]"

local mode = assert(cash.config({
    seats = SEATS, small_blind = SMALL_BLIND, big_blind = BIG_BLIND, starting_stack = STARTING_STACK,
}))
local big_blind = mode.levels[1].big_blind

local function parse_duel(spec)
    local sides = {}
    for profile, level in spec:gmatch("(%a+)/(%a+)") do
        sides[#sides + 1] = { profile_id = profile, difficulty = level }
    end
    assert(#sides == DUEL_SIDES, USAGE)
    return sides
end

local function apply_duel(options, argv, i)
    options.roster = "duel"
    if argv[i + 1] and argv[i + 1]:find("/", 1, true) then
        i = i + 1
        options.duel = parse_duel(argv[i])
    end
    return i
end

-- Handles the flag at argv[i] and returns the index of the last word it used.
local function apply_flag(options, argv, i)
    local word = argv[i]
    if word == "--base" then
        options.roster = "base"
    elseif word == "--level" then
        i = i + 1
        options.level = assert(argv[i], USAGE)
    elseif word == "--duel" then
        i = apply_duel(options, argv, i)
    elseif word == "--seed" then
        i = i + 1
        options.seed = assert(tonumber(argv[i]), USAGE)
    else
        options.hands = assert(tonumber(word), USAGE)
    end
    return i
end

local function parse_args(argv)
    local options = {
        hands = DEFAULT_HANDS, seed = SEED, roster = "characters", level = DEFAULT_LEVEL,
        duel = parse_duel(DEFAULT_DUEL),
    }
    local i = 1
    while i <= #argv do
        i = apply_flag(options, argv, i) + 1
    end
    return options
end

local function shuffled_indices(count, generator)
    local order = {}
    for i = 1, count do
        order[i] = i
    end
    return cards.shuffle(order, generator)
end

local function character_roster(generator)
    local all, roster = library.all(), {}
    for seat, index in ipairs(shuffled_indices(#all, generator)) do
        if seat > SEATS then
            break
        end
        local c = all[index]
        roster[seat] = { seat = seat, name = c.name, profile_id = c.profile_id, character_id = c.id }
    end
    return roster
end

-- Distinct profiles at every table while there are enough of them, so each one meets all the others.
local function base_roster(generator, options)
    local ids, roster = profiles.ids(), {}
    for seat, index in ipairs(shuffled_indices(#ids, generator)) do
        if seat > SEATS then
            break
        end
        roster[seat] = { seat = seat, name = "Bot " .. seat, profile_id = ids[index], difficulty = options.level }
    end
    return roster
end

local function duel_roster(_, options)
    local roster = {}
    for seat = 1, SEATS do
        local side = options.duel[(seat + 1) % DUEL_SIDES + 1]
        roster[seat] = {
            seat = seat, name = "Bot " .. seat, profile_id = side.profile_id, difficulty = side.difficulty,
        }
    end
    return roster
end

local ROSTERS = { characters = character_roster, base = base_roster, duel = duel_roster }

local function label_of(info, options, heat)
    if options.roster == "duel" then
        return info.profile_id .. "/" .. info.difficulty
    end
    local hot = SPLIT_BY_MOOD[info.profile_id] and heat >= TILTED_HEAT
    return hot and info.profile_id .. " (hot)" or info.profile_id
end

local function new_line()
    return {
        hands = 0, vpip = 0, pfr = 0, limps = 0, flops = 0, showdowns = 0, aggressive = 0, calls = 0,
        folds = 0, net = 0,
    }
end

local function new_flags()
    return {
        vpip = false, pfr = false, limp = false, flop = false, shown = false, aggressive = 0, calls = 0, folds = 0,
    }
end

local function note_preflop(flags, kind, raised)
    local raising = action_kinds.AGGRESSIVE[kind] == true
    flags.vpip = flags.vpip or raising or kind == action_kinds.CALL
    flags.pfr = flags.pfr or raising
    flags.limp = flags.limp or (kind == action_kinds.CALL and not raised)
end

local function note_postflop(flags, kind)
    if action_kinds.AGGRESSIVE[kind] then
        flags.aggressive = flags.aggressive + 1
    elseif kind == action_kinds.CALL then
        flags.calls = flags.calls + 1
    elseif kind == action_kinds.FOLD then
        flags.folds = flags.folds + 1
    end
end

local function on_street(reader, e)
    reader.street = e.street
    if e.street == "flop" then
        for seat, flags in pairs(reader.flags) do
            flags.flop = not reader.folded[seat]
        end
    end
end

local function on_acted(reader, e)
    local flags, raising = reader.flags[e.seat], action_kinds.AGGRESSIVE[e.action] == true
    if reader.street == "preflop" then
        note_preflop(flags, e.action, reader.raised)
        reader.raised = reader.raised or raising
    else
        note_postflop(flags, e.action)
    end
    reader.folded[e.seat] = reader.folded[e.seat] or e.action == action_kinds.FOLD
end

local HANDLERS = {
    street_dealt = on_street,
    acted = on_acted,
    shown = function(reader, e)
        reader.flags[e.seat].shown = true
    end,
    hand_started = function(reader, e)
        reader.started = e.stacks
    end,
    hand_ended = function(reader, e)
        reader.ended = e.stacks
    end,
}

local function read_events(events, roster)
    local reader = { flags = {}, folded = {}, street = "preflop", raised = false }
    for _, info in ipairs(roster) do
        reader.flags[info.seat] = new_flags()
    end
    for _, e in ipairs(events) do
        local handler = HANDLERS[e.type]
        if handler then
            handler(reader, e)
        end
    end
    return reader.flags, reader.started, reader.ended
end

local function add_to_line(line, flags, net)
    line.hands = line.hands + 1
    line.vpip = line.vpip + (flags.vpip and 1 or 0)
    line.pfr = line.pfr + (flags.pfr and 1 or 0)
    line.limps = line.limps + (flags.limp and 1 or 0)
    line.flops = line.flops + (flags.flop and 1 or 0)
    line.showdowns = line.showdowns + (flags.shown and 1 or 0)
    line.aggressive = line.aggressive + flags.aggressive
    line.calls = line.calls + flags.calls
    line.folds = line.folds + flags.folds
    line.net = line.net + net
end

local function tally(lines, roster, events, heats, options)
    local flags, started, ended = read_events(events, roster)
    for _, info in ipairs(roster) do
        local label = label_of(info, options, heats[info.seat])
        lines[label] = lines[label] or new_line()
        add_to_line(lines[label], flags[info.seat], (ended[info.seat] - started[info.seat]) / big_blind)
    end
end

local function heats_of(s, roster)
    local heats = {}
    for _, info in ipairs(roster) do
        heats[info.seat] = session.mood(s, info.seat)
    end
    return heats
end

local function reseat(s, roster)
    for seat, entry in ipairs(s.seats) do
        if entry.status == statuses.OPEN then
            s = assert(session.seat(s, roster[seat], mode.starting_stack))
        end
    end
    return s
end

-- Every hand starts from full stacks so seats stay comparable, while moods carry over within a table. Seat 1
-- is a bot here, so its bust does not end the table.
local function restack(s, roster)
    local snapshot = session.snapshot(reseat(s, roster))
    snapshot.over = false
    for _, entry in ipairs(snapshot.seats) do
        entry.stack, entry.status = mode.starting_stack, statuses.ACTIVE
    end
    return assert(session.restore(snapshot))
end

-- The driver swaps an illegal bot action for a safe one without a reason, so a missing reason counts as a bug.
local function play_out(s, events, deps)
    local fallbacks = 0
    while session.current_hand(s).to_act do
        local new_events
        s, new_events = driver.bot_turn(s, deps)
        for _, event in ipairs(new_events) do
            events[#events + 1] = event
            fallbacks = fallbacks + (event.type == event_types.ACTED and not event.reason and 1 or 0)
        end
    end
    return s, fallbacks
end

local function play_hand(tbl, deps)
    local s = tbl.session
    local heats = heats_of(s, tbl.roster)
    local started, _, events = assert(session.start_hand(restack(s, tbl.roster)))
    local finished, fallbacks = play_out(started, events, deps)
    tbl.session = assert(session.finish_hand(finished, session.current_hand(finished)))
    return events, heats, fallbacks
end

local function new_table(roster, seed)
    local s = assert(session.new(mode, roster, seed))
    return { session = s, roster = roster, left = TABLE_HANDS }
end

local function simulate(options)
    local generator, lines, problems = rng.new(options.seed), {}, { errors = 0, fallbacks = 0 }
    local deps, tbl = { clock = clock.stepping(), budget_ms = BUDGET_MS }, nil
    for hand = 1, options.hands do
        if not tbl or tbl.left == 0 then
            tbl = new_table(ROSTERS[options.roster](generator, options), options.seed + hand)
        end
        tbl.left = tbl.left - 1
        local ok, events, heats, fallbacks = pcall(play_hand, tbl, deps)
        if ok then
            tally(lines, tbl.roster, events, heats, options)
            problems.fallbacks = problems.fallbacks + fallbacks
        else
            problems.errors = problems.errors + 1
            tbl.left = 0
            io.stderr:write(string.format("engine error in hand %d: %s\n", hand, tostring(events)))
        end
    end
    return lines, problems
end

local function percent(part, whole)
    return whole > 0 and PERCENT * part / whole or 0
end

local function print_line(label, line)
    print(string.format("%-14s %8d %6.1f %6.1f %6.2f %6.1f %6.1f %6.1f %8.1f", label, line.hands,
        percent(line.vpip, line.hands), percent(line.pfr, line.hands),
        line.calls > 0 and line.aggressive / line.calls or 0,
        percent(line.showdowns, line.flops), percent(line.limps, line.hands),
        percent(line.folds, line.folds + line.calls + line.aggressive),
        HANDS_PER_REPORT_UNIT * line.net / line.hands))
end

local function report(lines, problems)
    print(string.format("%-14s %8s %6s %6s %6s %6s %6s %6s %8s", "group", "hands", "VPIP", "PFR", "AF", "WTSD",
        "limp%", "fold%", "bb/100"))
    local labels = {}
    for label in pairs(lines) do
        labels[#labels + 1] = label
    end
    table.sort(labels)
    for _, label in ipairs(labels) do
        print_line(label, lines[label])
    end
    print(string.format("engine errors: %d, illegal bot actions replaced: %d", problems.errors, problems.fallbacks))
end

local function main()
    local options = parse_args(arg or {})
    local started = os.clock()
    report(simulate(options))
    print(string.format("%d hands in %.1f s", options.hands, os.clock() - started))
end

main()
