local academy = require("poker/ui/gateway/academy")
local career_rules = require("poker/career/career")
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

local function welcome_data(deps)
    local current = deps.game:career()
    return { career = current, minimum_buy_in = career_rules.cheapest_buy_in(current),
        first_venue = deps.venues.all(deps.language)[1] }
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
    local game, library, lang = deps.game, deps.library, deps.language
    return {
        session_end = function() return session_end_data(deps) end,
        stake = function() return stake_data(deps) end,
        career_over = function()
            return career_views.career_over({ summary = game:summary(), characters = characters.by_id(library, lang),
                minimum_buy_in = career_rules.cheapest_buy_in(game:career()) })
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
            return { character = characters.public(library.get(args.character_id, lang)),
                record = game:career().met[args.character_id], observed = game:observed(args.character_id) }
        end,
    }
end

local function hand_data(deps, args)
    local game = deps.game
    local record = game:record(args.id)
    if not record then return util.fail("unknown_hand", args.id) end
    return { record = record, hero_seat = HERO_SEAT, bookmarked = game:is_bookmarked(record.id),
        venue = record.venue_id and deps.venues.get(record.venue_id, deps.language) or nil }
end

-- Without a scope it is every hand. With one it is a single visit, which has no hands yet right after sitting.
local function history_data(deps, args)
    local all = summaries.of_rows(deps.game:rows(), deps.game)
    local venues = deps.venues.all(deps.language)
    if not (args.run_id or args.oldest_id) then return { summaries = all, venues = venues } end
    local hands = summaries.within(all, args)
    return { summaries = hands, venues = venues, game = summaries.games(hands)[1] or { hands = 0, net = 0 } }
end

local function history_loaders(deps)
    local game = deps.game
    return {
        stats = function()
            local rows = game:rows()
            return { metrics = deps.metrics.compute(rows), nets = summaries.nets_oldest_first(rows) }
        end,
        games = function()
            return { games = summaries.games(summaries.of_rows(game:rows(), game)),
                venues = deps.venues.all(deps.language) }
        end,
        history = function(args) return history_data(deps, args) end,
        hand = function(args) return hand_data(deps, args) end,
    }
end

local function loaders(deps)
    local out = {}
    for _, group in ipairs({ career_loaders(deps), ending_loaders(deps), library_loaders(deps),
        history_loaders(deps), academy.loaders(deps) }) do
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
        effects = util.merge(effects.build(deps), academy.effects(deps)),
    }
end

return gateway
