local career_views = require("poker/ui/gateway/career_views")
local demo_career = require("support/demo/career")
local demo_records = require("support/demo/records")
local util = require("poker/core/util")

local demo_gateway = {}

local DEFAULT_PREFERENCES = { coach = true, pause = true }
local MINIMUM_BUY_IN = 2000
local SESSION = { bought_in = 10000, chips = 12850, hands = 47 }

function demo_gateway.venue_by_id(id)
    for _, venue in ipairs(demo_career.venues()) do
        if venue.id == id then return venue end
    end
    return nil
end

local function characters_of(venue_id)
    local out = {}
    for _, character in ipairs(demo_career.characters()) do
        for _, id in ipairs(character.venues) do
            if id == venue_id then out[#out + 1] = character end
        end
    end
    return out
end

local function character_by_id(id)
    return demo_career.character_map()[id]
end

local function drill_data(args)
    local drill = demo_records.drill(args.kind)
    return { drill = drill, check = demo_records.check(drill) }
end

local function characters_index()
    return demo_career.character_map()
end

local function career_loaders(state)
    return {
        home = function()
            return { career = demo_career.career(), venues = demo_career.venues(), resume = demo_career.resume(),
                by_id = characters_index() }
        end,
        venue = function(args)
            return { venue = demo_gateway.venue_by_id(args.venue_id), career = demo_career.career(),
                characters = characters_of(args.venue_id), by_id = characters_index() }
        end,
        welcome = function()
            local first = demo_career.venues()[1]
            return { career = demo_career.career(), minimum_buy_in = first.buy_in.min, first_venue = first }
        end,
        settings = function() return { preferences = state.preferences } end,
    }
end

local function ending_loaders()
    return {
        session_end = function()
            return { venue = demo_gateway.venue_by_id("central_club"), bought_in = SESSION.bought_in,
                chips = SESSION.chips, hands = SESSION.hands, bankroll = demo_career.career().bankroll + SESSION.chips,
                by_id = characters_index() }
        end,
        stake = function()
            local venue = demo_gateway.venue_by_id("sunday_deepstack")
            return { stake = { phase = "offered", backer = "ch_046", venue_id = venue.id, entry = venue.buy_in.min },
                venue = venue, by_id = characters_index() }
        end,
        career_over = function()
            return { summary = demo_career.over_summary(), characters = demo_career.character_map(),
                minimum_buy_in = MINIMUM_BUY_IN }
        end,
        hall = function() return { careers = demo_career.hall(), characters = demo_career.character_map() } end,
    }
end

local function library_loaders()
    return {
        library = function()
            return { characters = demo_career.characters(), met = demo_career.career().met,
                venues = demo_career.venues() }
        end,
        character = function(args)
            local character = character_by_id(args.character_id)
            return { character = character, record = demo_career.career().met[character.id],
                observed = demo_career.observed() }
        end,
        training = function() return { progress = { pot_odds = { done = 12, correct = 9 } } } end,
        drill = drill_data,
    }
end

local function history_loaders()
    return {
        stats = function() return { metrics = demo_career.metrics(), nets = demo_career.series() } end,
        history = function() return { summaries = demo_career.summaries() } end,
        hand = function() return { record = demo_records.hand_record() } end,
    }
end

local VIEW_OF = {
    home = career_views.home, venue = career_views.venue, stake = career_views.stake,
    career_over = career_views.career_over, hall = career_views.hall, library = career_views.library,
}

local function loaders(state)
    local out = career_loaders(state)
    for _, group in ipairs({ ending_loaders(), library_loaders(), history_loaders() }) do
        out = util.merge(out, group)
    end
    return out
end

local function effects(state)
    return {
        sit = function(outcome) return { exit = true, result = { sit = outcome } } end,
        resume = function() return { exit = true, result = { resume = true } } end,
        rest = function() end,
        welcome_done = function() return { reset = "home" } end,
        accept_stake = function() return { reset = "home" } end,
        decline_stake = function() return { reset = "career_over" } end,
        new_career = function() return { reset = "home" } end,
        next_drill = function(outcome)
            return { replace = "drill", args = { kind = outcome.kind, done = outcome.done, correct = outcome.correct } }
        end,
        set_preference = function(outcome) state.preferences[outcome.key] = outcome.value end,
        set_language = function(outcome) state.preferences.language = outcome.value end,
    }
end

function demo_gateway.new()
    local state = { preferences = { coach = DEFAULT_PREFERENCES.coach, pause = DEFAULT_PREFERENCES.pause } }
    local load_by_name = loaders(state)
    return {
        -- A spec can change the plain data before the views work out what the screen reads from it.
        load = function(name, args, change)
            local loader = load_by_name[name]
            if not loader then return nil, { code = "unknown_screen", detail = name } end
            local base = loader(args or {})
            if change then change(base) end
            local view = VIEW_OF[name]
            return view and view(base) or base
        end,
        effects = effects(state),
    }
end

return demo_gateway
