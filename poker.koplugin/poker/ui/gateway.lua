local replay = require("poker/stats/replay")
local session = require("poker/core/engine/session")
local staking = require("poker/career/staking")
local util = require("poker/core/util")

local gateway = {}

local HERO_SEAT = session.HUMAN_SEAT
local WELCOMED = "welcomed"
local LANGUAGE_KEY = "language"

-- Screens get a character as the player can know it. The nickname, the profile and the difficulty
-- stay behind, so no model can show them even by mistake.
local function public_character(character)
    return {
        id = character.id, name = character.name, age = character.age, origin = character.origin,
        bio = character.bio, venues = character.venues,
    }
end

local function public_characters(list)
    local out = {}
    for index, character in ipairs(list) do out[index] = public_character(character) end
    return out
end

-- A screen names only a few characters, so each one is resolved the first time it is asked for.
local function characters_by_id(library, lang)
    return setmetatable({}, { __index = function(known, id)
        local character = library.get(id, lang)
        if not character then return nil end
        known[id] = public_character(character)
        return known[id]
    end })
end

-- The game saves the venue name of the day it was written, so the screens take it from the venue instead.
local function localized_resume(resume, venues, lang)
    if not resume then return nil end
    return util.merge(resume, { venue_name = venues.get(resume.venue_id, lang).name })
end

local function cheapest_buy_in(venues)
    local lowest
    for _, venue in ipairs(venues) do
        if not lowest or venue.buy_in.min < lowest then lowest = venue.buy_in.min end
    end
    return lowest or 0
end

-- A failed save leaves the game unchanged in memory, so raising lets the hub report it instead of moving on.
local function assert_saved(ok, err)
    if ok == nil and err ~= nil then error(err) end
end

local RECORD_SUMMARIES = util.memo(nil, true)

local function build_summary(record)
    local run = replay.build(record, HERO_SEAT)
    local last = run.streets[#run.streets]
    return { id = record.id, hand_number = record.hand_number, net = run.net, hero = run.hero_cards or {},
        board = last.board, venue_id = record.venue_id, day = record.day, run_id = record.run_id,
        position = record.position, hero_hand = record.hero_hand, pot = record.pot or run.pot,
        hero_all_in = record.hero_all_in == true, big_blind = run.big_blind, flagged = replay.flagged(record) }
end

local function summary_of(record)
    return RECORD_SUMMARIES.fetch(record, build_summary, record)
end

local function summaries_of(records, game)
    local out = {}
    for index, record in ipairs(records) do
        local summary = summary_of(record)
        out[index] = util.merge(summary, { bookmarked = game:is_bookmarked(summary.id) })
    end
    return out
end

local function nets_oldest_first(records)
    local out = {}
    for index = #records, 1, -1 do out[#out + 1] = summary_of(records[index]).net end
    return out
end

local SESSION_LIMIT = 300

-- Records come newest first. A session saved without its run id falls back to the newest record's run, and
-- hands saved without any run to the count the session reports.
local function session_hands(game, last)
    local records, out = game:session_records(last.run_id), {}
    for index = 1, math.min(#records, last.hands, SESSION_LIMIT) do
        table.insert(out, 1, summary_of(records[index]))
    end
    return out
end

local function session_end_data(deps)
    local game, last = deps.game, deps.game:last_session()
    if not last then return util.fail("no_session") end
    return { venue = deps.venues.get(last.venue_id, deps.language), bought_in = last.bought_in, chips = last.chips,
        session_hands = session_hands(game, last), hands = last.hands, bankroll = game:career().bankroll,
        placement = last.placement, players = last.players,
        over = game:is_over(), forfeited = last.forfeited, backer = last.backer, backer_share = last.backer_share,
        reputation_gain = last.reputation_gain, stake_offered = staking.is_offered(game:career()),
        by_id = characters_by_id(deps.library, deps.language) }
end

local function stake_data(deps)
    local offer = deps.game:stake()
    if not (offer and staking.is_offered(deps.game:career())) then return util.fail("no_stake") end
    return { stake = offer, venue = deps.venues.get(offer.venue_id, deps.language),
        by_id = characters_by_id(deps.library, deps.language) }
end

local function drill_data(deps, args)
    local drill = deps.drills.generate(args.kind, deps.new_rng())
    return { drill = drill, check = function(option_id)
        local result = deps.drills.check(drill, option_id, deps.t)
        if result then deps.game:note_drill(drill.kind, result.correct) end
        return result
    end }
end

local function welcome_data(deps)
    local all = deps.venues.all(deps.language)
    return { career = deps.game:career(), minimum_buy_in = cheapest_buy_in(all), first_venue = all[1] }
end

local function career_loaders(deps)
    local game, venues, library, lang = deps.game, deps.venues, deps.library, deps.language
    return {
        home = function()
            return { career = game:career(), venues = venues.all(lang),
                resume = localized_resume(game:resume_info(), venues, lang),
                by_id = characters_by_id(library, lang), last_session = game:last_session() }
        end,
        venue = function(args)
            return { venue = venues.get(args.venue_id, lang), career = game:career(),
                characters = public_characters(library.for_venue(args.venue_id, lang)),
                by_id = characters_by_id(library, lang) }
        end,
        welcome = function() return welcome_data(deps) end,
        settings = function()
            return { preferences = game:preferences(), table_open = game:resume_info() ~= nil }
        end,
    }
end

local function ending_loaders(deps)
    local game, venues, library, lang = deps.game, deps.venues, deps.library, deps.language
    return {
        session_end = function() return session_end_data(deps) end,
        stake = function() return stake_data(deps) end,
        career_over = function()
            return { summary = game:summary(), characters = characters_by_id(library, lang),
                minimum_buy_in = cheapest_buy_in(venues.all(lang)) }
        end,
        hall = function()
            return { careers = game:hall_entries(), characters = characters_by_id(library, lang) }
        end,
    }
end

local function library_loaders(deps)
    local game, library, lang = deps.game, deps.library, deps.language
    return {
        library = function()
            return { characters = public_characters(library.all(lang)), met = game:career().met,
                venues = deps.venues.all(lang) }
        end,
        character = function(args)
            local data = { character = public_character(library.get(args.character_id, lang)),
                record = game:career().met[args.character_id], observed = game:observed(args.character_id) }
            game:release_history()
            return data
        end,
        training = function() return { progress = game:drill_progress() } end,
        drill = function(args) return drill_data(deps, args) end,
    }
end

local function hand_data(deps, args)
    local game = deps.game
    local record = game:record(args.id)
    if not record then return util.fail("unknown_hand", args.id) end
    return { record = record, hero_seat = HERO_SEAT, bookmarked = game:is_bookmarked(record.id),
        venue = record.venue_id and deps.venues.get(record.venue_id, deps.language) or nil }
end

-- The screens keep summaries and numbers, never the records, so the ring is given back once they are built.
local function from_ring(game, build)
    local data = build(game:records())
    game:release_history()
    return data
end

local function history_loaders(deps)
    local game = deps.game
    return {
        stats = function()
            return from_ring(game, function(records)
                return { metrics = deps.metrics.compute(records, HERO_SEAT), nets = nets_oldest_first(records) }
            end)
        end,
        history = function()
            return from_ring(game, function(records)
                return { summaries = summaries_of(records, game), venues = deps.venues.all(deps.language) }
            end)
        end,
        hand = function(args) return hand_data(deps, args) end,
    }
end

local function loaders(deps)
    local out = {}
    for _, group in ipairs({ career_loaders(deps), ending_loaders(deps), library_loaders(deps),
        history_loaders(deps) }) do
        out = util.merge(out, group)
    end
    return out
end

local function session_effects(deps)
    local game = deps.game
    return {
        sit = function(outcome) return { exit = true, result = { sit = outcome } } end,
        resume = function() return { exit = true, result = { resume = true } } end,
        new_career = function()
            game:new_career()
            return { reset = "home" }
        end,
        next_drill = function(outcome)
            return { replace = "drill", args = { kind = outcome.kind, done = outcome.done, correct = outcome.correct } }
        end,
        set_preference = function(outcome) game:set_preference(outcome.key, outcome.value) end,
        set_language = function(outcome)
            if game:set_preference(LANGUAGE_KEY, outcome.value) then
                return { exit = true, result = { language_changed = true } }
            end
        end,
    }
end

local function career_effects(deps)
    local game = deps.game
    return {
        welcome_done = function()
            game:set_preference(WELCOMED, true)
            return { reset = "home" }
        end,
        rest = function() assert_saved(game:rest()) end,
        toggle_bookmark = function(outcome) assert_saved(game:toggle_bookmark(outcome.id)) end,
        accept_stake = function()
            assert_saved(game:accept_stake())
            return { reset = "home" }
        end,
        decline_stake = function()
            assert_saved(game:decline_stake())
            return { reset = game:is_over() and "career_over" or "home" }
        end,
    }
end

function gateway.new(deps)
    local by_name = loaders(deps)
    return {
        load = function(name, args)
            local loader = by_name[name]
            if not loader then return util.fail("unknown_screen", name) end
            return loader(args or {})
        end,
        effects = util.merge(session_effects(deps), career_effects(deps)),
    }
end

return gateway
