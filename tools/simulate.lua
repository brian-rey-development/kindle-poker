package.path = "poker.koplugin/?.lua;" .. package.path

local cards = require("poker/core/cards")
local cash = require("poker/modes/cash")
local driver = require("poker/play/driver")
local library = require("poker/ai/library")
local profiles = require("poker/ai/profiles")
local rng = require("poker/core/rng")
local session = require("poker/core/engine/session")

local DEFAULT_HANDS = 20000
local SEATS = 6
local SEED = 20261209
local BUDGET_MS = 8
local CLOCK_STEP_MS = 1
local PERCENT = 100
local HANDS_PER_REPORT_UNIT = 100
local DEFAULT_DUEL = "tag/hard,station/easy"

local USAGE = "usage: luajit tools/simulate.lua [hands] [--base] [--duel [profile/level,profile/level]] [--seed N]"

local mode = assert(cash.config({ seats = SEATS }))
local big_blind = mode.levels[1].big_blind

local function parse_duel(spec)
    local sides = {}
    for profile, level in spec:gmatch("(%a+)/(%a+)") do
        sides[#sides + 1] = { profile_id = profile, difficulty = level }
    end
    assert(#sides == 2, USAGE)
    return sides
end

-- Handles the flag at argv[i] and returns the index of the last word it used.
local function apply_flag(options, argv, i)
    local word = argv[i]
    if word == "--base" then
        options.roster = "base"
    elseif word == "--duel" then
        options.roster = "duel"
        if argv[i + 1] and argv[i + 1]:find("/", 1, true) then
            i = i + 1
            options.duel = parse_duel(argv[i])
        end
    elseif word == "--seed" then
        i = i + 1
        options.seed = assert(tonumber(argv[i]), USAGE)
    else
        options.hands = assert(tonumber(word), USAGE)
    end
    return i
end

local function parse_args(argv)
    local options = { hands = DEFAULT_HANDS, seed = SEED, roster = "characters", duel = parse_duel(DEFAULT_DUEL) }
    local i = 1
    while i <= #argv do
        i = apply_flag(options, argv, i) + 1
    end
    return options
end

local function step_clock()
    local now = 0
    return {
        now_ms = function()
            now = now + CLOCK_STEP_MS
            return now
        end,
    }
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

local function base_roster(generator)
    local list, roster = profiles.list(), {}
    for seat = 1, SEATS do
        local profile = list[rng.next_int(generator, #list)]
        roster[seat] = { seat = seat, name = "Bot " .. seat, profile_id = profile.id, difficulty = "normal" }
    end
    return roster
end

local function duel_roster(_, options)
    local roster = {}
    for seat = 1, SEATS do
        local side = options.duel[(seat + 1) % 2 + 1]
        roster[seat] = {
            seat = seat, name = "Bot " .. seat, profile_id = side.profile_id, difficulty = side.difficulty,
        }
    end
    return roster
end

local ROSTERS = { characters = character_roster, base = base_roster, duel = duel_roster }

local function label_of(info, options)
    if options.roster == "duel" then
        return info.profile_id .. "/" .. info.difficulty
    end
    return info.profile_id
end

local function new_line()
    return { hands = 0, vpip = 0, pfr = 0, aggressive = 0, calls = 0, showdowns = 0, net = 0 }
end

local function new_flags()
    return { vpip = false, pfr = false, aggressive = 0, calls = 0, shown = false }
end

local function note_action(flags, street, kind)
    local raising = kind == "bet" or kind == "raise"
    if street == "preflop" then
        flags.vpip = flags.vpip or raising or kind == "call"
        flags.pfr = flags.pfr or raising
    elseif raising then
        flags.aggressive = flags.aggressive + 1
    elseif kind == "call" then
        flags.calls = flags.calls + 1
    end
end

local function read_events(events, roster)
    local flags, street, started, ended = {}, "preflop", nil, nil
    for _, info in ipairs(roster) do
        flags[info.seat] = new_flags()
    end
    for _, e in ipairs(events) do
        if e.type == "street_dealt" then
            street = e.street
        elseif e.type == "acted" then
            note_action(flags[e.seat], street, e.action)
        elseif e.type == "shown" then
            flags[e.seat].shown = true
        elseif e.type == "hand_started" then
            started = e.stacks
        elseif e.type == "hand_ended" then
            ended = e.stacks
        end
    end
    return flags, started, ended
end

local function add_to_line(line, flags, net)
    line.hands = line.hands + 1
    line.vpip = line.vpip + (flags.vpip and 1 or 0)
    line.pfr = line.pfr + (flags.pfr and 1 or 0)
    line.aggressive = line.aggressive + flags.aggressive
    line.calls = line.calls + flags.calls
    line.showdowns = line.showdowns + (flags.shown and 1 or 0)
    line.net = line.net + net
end

local function tally(lines, roster, events, options)
    local flags, started, ended = read_events(events, roster)
    for _, info in ipairs(roster) do
        local label = label_of(info, options)
        lines[label] = lines[label] or new_line()
        add_to_line(lines[label], flags[info.seat], (ended[info.seat] - started[info.seat]) / big_blind)
    end
end

-- The driver swaps an illegal bot action for a safe one without a reason, so a missing reason counts as a bug.
local function play_hand(roster, seed, deps)
    local s, _, events = assert(session.start_hand(assert(session.new(mode, roster, seed))))
    local fallbacks = 0
    while session.current_hand(s).to_act do
        local new_events
        s, new_events = driver.bot_turn(s, deps)
        for _, event in ipairs(new_events) do
            events[#events + 1] = event
            fallbacks = fallbacks + (event.type == "acted" and not event.reason and 1 or 0)
        end
    end
    return events, fallbacks
end

local function simulate(options)
    local generator, lines, problems = rng.new(options.seed), {}, { errors = 0, fallbacks = 0 }
    local deps = { clock = step_clock(), budget_ms = BUDGET_MS }
    for hand = 1, options.hands do
        local roster = ROSTERS[options.roster](generator, options)
        local ok, events, fallbacks = pcall(play_hand, roster, options.seed + hand, deps)
        if ok then
            tally(lines, roster, events, options)
            problems.fallbacks = problems.fallbacks + fallbacks
        else
            problems.errors = problems.errors + 1
            io.stderr:write(string.format("engine error in hand %d: %s\n", hand, tostring(events)))
        end
    end
    return lines, problems
end

local function percent(part, whole)
    return whole > 0 and PERCENT * part / whole or 0
end

local function print_line(label, line)
    print(string.format("%-14s %8d %6.1f %6.1f %6.2f %6.1f %8.1f", label, line.hands,
        percent(line.vpip, line.hands), percent(line.pfr, line.hands),
        line.calls > 0 and line.aggressive / line.calls or 0,
        percent(line.showdowns, line.hands), HANDS_PER_REPORT_UNIT * line.net / line.hands))
end

local function report(lines, problems)
    print(string.format("%-14s %8s %6s %6s %6s %6s %8s", "group", "hands", "VPIP", "PFR", "AF", "SD%", "bb/100"))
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
