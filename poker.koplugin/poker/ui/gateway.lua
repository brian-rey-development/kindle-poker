local career_views = require("poker/ui/gateway/career_views")
local characters = require("poker/ui/gateway/characters")
local effects = require("poker/ui/gateway/effects")
local session = require("poker/core/engine/session")
local staking = require("poker/career/staking")
local summaries = require("poker/ui/gateway/summaries")
local util = require("poker/core/util")

local gateway = {}

local HERO_SEAT = session.HUMAN_SEAT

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

local function session_end_data(deps)
    local game, last = deps.game, deps.game:last_session()
    if not last then return util.fail("no_session") end
    return { venue = deps.venues.get(last.venue_id, deps.language), bought_in = last.bought_in, chips = last.chips,
        session_hands = summaries.of_session(game, last), hands = last.hands, bankroll = game:career().bankroll,
        placement = last.placement, players = last.players,
        over = game:is_over(), forfeited = last.forfeited, backer = last.backer, backer_share = last.backer_share,
        reputation_gain = last.reputation_gain, stake_offered = staking.is_offered(game:career()),
        by_id = characters.by_id(deps.library, deps.language) }
end

local function stake_data(deps)
    local offer = deps.game:stake()
    if not (offer and staking.is_offered(deps.game:career())) then return util.fail("no_stake") end
    return career_views.stake({ stake = offer, venue = deps.venues.get(offer.venue_id, deps.language),
        by_id = characters.by_id(deps.library, deps.language) })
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
            return career_views.home({ career = game:career(), venues = venues.all(lang),
                resume = localized_resume(game:resume_info(), venues, lang),
                by_id = characters.by_id(library, lang) })
        end,
        venue = function(args)
            return career_views.venue({ venue = venues.get(args.venue_id, lang), career = game:career(),
                characters = characters.public_list(library.for_venue(args.venue_id, lang)),
                by_id = characters.by_id(library, lang) })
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
            return career_views.career_over({ summary = game:summary(), characters = characters.by_id(library, lang),
                minimum_buy_in = cheapest_buy_in(venues.all(lang)) })
        end,
        hall = function()
            return career_views.hall({ careers = game:hall_entries(), characters = characters.by_id(library, lang) })
        end,
    }
end

local function library_loaders(deps)
    local game, library, lang = deps.game, deps.library, deps.language
    return {
        library = function()
            return career_views.library({ characters = characters.public_list(library.all(lang)),
                met = game:career().met, venues = deps.venues.all(lang) })
        end,
        character = function(args)
            local data = { character = characters.public(library.get(args.character_id, lang)),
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
                return { metrics = deps.metrics.compute(records, HERO_SEAT),
                    nets = summaries.nets_oldest_first(records) }
            end)
        end,
        history = function()
            return from_ring(game, function(records)
                return { summaries = summaries.of_records(records, game), venues = deps.venues.all(deps.language) }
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

function gateway.new(deps)
    local by_name = loaders(deps)
    return {
        load = function(name, args)
            local loader = by_name[name]
            if not loader then return util.fail("unknown_screen", name) end
            return loader(args or {})
        end,
        effects = effects.build(deps),
    }
end

return gateway
