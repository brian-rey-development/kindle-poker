local replay = require("poker/ui/models/replay")
local stats = require("poker/ui/models/stats")

local gateway = {}

local HERO_SEAT = 1
local HISTORY_LIMIT = 60

local function index_by_id(characters)
    local out = {}
    for _, character in ipairs(characters) do out[character.id] = character end
    return out
end

local function find_venue(venues, id)
    for _, venue in ipairs(venues) do
        if venue.id == id then return venue end
    end
    return nil
end

local function cheapest_buy_in(venues)
    local lowest
    for _, venue in ipairs(venues) do
        if not lowest or venue.buy_in.min < lowest then lowest = venue.buy_in.min end
    end
    return lowest or 0
end

local function summary_of(record)
    local run = replay.build(record, HERO_SEAT)
    local last = run.streets[#run.streets]
    return { hand_number = record.hand_number, net = run.net, hero = run.hero_cards or {}, board = last.board }
end

local function summaries_of(records)
    local out = {}
    for index = 1, math.min(#records, HISTORY_LIMIT) do out[index] = summary_of(records[index]) end
    return out
end

local function nets_oldest_first(records)
    local out = {}
    for index = #records, 1, -1 do out[#out + 1] = replay.build(records[index], HERO_SEAT).net end
    return out
end

local function loaders(deps)
    local app, library, venues = deps.app, deps.library, deps.venues
    local function characters() return index_by_id(library.all()) end
    return {
        home = function()
            local career = app.career()
            return { career = career, venues = venues.all(), resume = app.resume(), days = app.days(career) }
        end,
        venue = function(args)
            return { venue = find_venue(venues.all(), args.venue_id), career = app.career(),
                characters = library.for_venue(args.venue_id) }
        end,
        session_end = function()
            local last = app.last_session()
            return { venue = find_venue(venues.all(), last.venue_id), bought_in = last.bought_in, chips = last.chips,
                hands = last.hands, bankroll = app.career().bankroll }
        end,
        career_over = function()
            return { summary = deps.career.summary(app.career()), characters = characters(),
                minimum_buy_in = cheapest_buy_in(venues.all()) }
        end,
        hall = function() return { careers = app.hall(), characters = characters() } end,
        library = function()
            return { characters = library.all(), met = app.career().met, venues = venues.all() }
        end,
        character = function(args)
            local character = library.get(args.character_id)
            return { character = character, profile = library.profile_for(character),
                record = app.career().met[character.id] }
        end,
        training = function() return { progress = app.drill_progress() } end,
        drill = function(args)
            local drill = deps.drills.generate(args.kind, deps.new_rng())
            return { drill = drill, check = function(option_id) return deps.drills.check(drill, option_id) end }
        end,
        stats = function()
            local records = app.records()
            return { metrics = deps.metrics.compute(records, HERO_SEAT),
                series = stats.cumulative(nets_oldest_first(records)) }
        end,
        history = function() return { summaries = summaries_of(app.records()) } end,
        hand = function(args) return { record = app.record(args.hand_number), hero_seat = HERO_SEAT } end,
        settings = function()
            return { preferences = app.preferences.get(), language = app.language() }
        end,
    }
end

local function effects(deps)
    local app = deps.app
    return {
        sit = function(outcome) return { exit = true, result = { sit = outcome } } end,
        resume = function() return { exit = true, result = { resume = true } } end,
        new_career = function()
            app.new_career()
            return { reset = "home" }
        end,
        next_drill = function(outcome)
            return { replace = "drill", args = { kind = outcome.kind, done = outcome.done, correct = outcome.correct } }
        end,
        set_preference = function(outcome) app.preferences.set(outcome.key, outcome.value) end,
    }
end

function gateway.new(deps)
    local by_name = loaders(deps)
    return {
        load = function(name, args)
            local loader = by_name[name]
            if not loader then return nil, { code = "unknown_screen", detail = name } end
            return loader(args or {})
        end,
        effects = effects(deps),
    }
end

return gateway
