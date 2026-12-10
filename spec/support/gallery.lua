local demo_career = require("support/demo/career")
local academy_scenes = require("support/academy_scenes")
local common = require("poker/ui/models/common")
local demo_gateway = require("support/demo/gateway")
local payouts = require("poker/career/payouts")
local primitives = require("support/primitives_scene")
local registry = require("poker/ui/models/registry")
local staking = require("poker/career/staking")

local gallery = {}

local SCREENS = registry.screens()
local SEVEN_FIGURES = 1000000000
local POOR_BANKROLL = 900
local FRESH_BANKROLL = 20000
local TOURNAMENT_PLACE = 14

local function scene(name, screen, data, args, mutate)
    local model = SCREENS[screen]
    local state = model.initial(args or {}, data)
    if mutate then state = mutate(model, state, data) end
    return { name = name, screen = screen, state = state, data = data }
end

local function load(screen, args, change)
    return demo_gateway.new().load(screen, args, change)
end

local function with_bankroll(data, bankroll)
    data.career.bankroll = bankroll
    data.career.peak_bankroll = math.max(data.career.peak_bankroll, bankroll)
    return data
end

local function unlock_all(data)
    data.career.unlocked_venues = {}
    for _, venue in ipairs(data.venues) do data.career.unlocked_venues[venue.id] = true end
end

local function stake_of(phase)
    return { phase = phase, backer = "ch_046", venue_id = "sunday_deepstack", entry = 10000 }
end

local function without_table(base)
    base.resume = nil
end

local function fresh_home(base)
    without_table(base)
    with_bankroll(base, FRESH_BANKROLL)
    base.career.unlocked_venues, base.career.hands = { home_game = true }, 0
    base.career.peak_bankroll = FRESH_BANKROLL
    base.career.reputation, base.career.news, base.career.day = 0, {}, 1
end

local function rich_home(base)
    with_bankroll(base, SEVEN_FIGURES)
    unlock_all(base)
end

local function offered_home(base)
    without_table(base)
    base.career.bankroll, base.career.stake = POOR_BANKROLL, stake_of("offered")
end

local function staked_home(base)
    without_table(base)
    base.career.stake = stake_of("active")
end

local function home_variants()
    return {
        scene("home", "home", load("home")),
        scene("home_rich", "home", load("home", nil, rich_home)),
        scene("home_fresh", "home", load("home", nil, fresh_home)),
        scene("home_stake_offered", "home", load("home", nil, offered_home)),
        scene("home_stake_active", "home", load("home", nil, staked_home)),
    }
end

local function venue_scene(name, venue_id, bankroll, adjust)
    local data = load("venue", { venue_id = venue_id }, function(base)
        if bankroll then with_bankroll(base, bankroll) end
        if adjust then adjust(base) end
    end)
    return scene(name, "venue", data, { venue_id = venue_id })
end

local function open_to(venue_id)
    return function(data) data.career.unlocked_venues[venue_id] = true end
end

local function venue_variants()
    return {
        venue_scene("venue_home_game", "home_game", FRESH_BANKROLL, open_to("home_game")),
        venue_scene("venue_central_club", "central_club"),
        venue_scene("venue_westbury", "westbury_arms", nil, open_to("westbury_arms")),
        venue_scene("venue_tournament", "sunday_deepstack", 90000, open_to("sunday_deepstack")),
        venue_scene("venue_tournament_today", "sunday_deepstack", 90000, function(data)
            open_to("sunday_deepstack")(data)
            data.career.day = data.venue.weekday
        end),
        venue_scene("venue_short", "central_club", POOR_BANKROLL),
        venue_scene("venue_reputation", "montecarlo_high_roller", SEVEN_FIGURES),
    }
end

local function access_variants()
    return {
        venue_scene("venue_invited", "westbourne_private", SEVEN_FIGURES, function(data)
            data.career.reputation = 40
            open_to("westbourne_private")(data)
        end),
        venue_scene("venue_invitation_needed", "westbourne_private", SEVEN_FIGURES, function(data)
            data.career.reputation, data.career.invitations = 40, {}
        end),
        venue_scene("venue_staked", "sunday_deepstack", POOR_BANKROLL, function(data)
            data.career.day = data.venue.weekday
            data.career.stake = stake_of("active")
        end),
        venue_scene("venue_seven_figures", "harbour_room", SEVEN_FIGURES, function(data)
            data.career.reputation = 300
            open_to("harbour_room")(data)
        end),
    }
end

local function history_variants()
    local streets = {}
    for index = 1, 4 do
        streets[index] = scene("hand_street_" .. index, "hand", load("hand"), {}, function()
            return { street = index }
        end)
    end
    return { scene("history", "history", load("history")), unpack(streets) }
end

local function visit(venue_id, net)
    return { venue_id = venue_id, day = 128, hands = 500, net = net, oldest_id = 1, newest_id = 500 }
end

-- The longest names and amounts a visit can show, a tournament, and a table with no hand finished yet.
local function games_variants()
    local history, venues = load("history"), demo_career.venues()
    local visits = { visit("pacific_high_limit", -SEVEN_FIGURES), visit("pacific_super_high_roller", 0),
        visit("home_game", SEVEN_FIGURES) }
    return {
        scene("games", "games", { games = visits, venues = venues }),
        scene("games_empty", "games", { games = {}, venues = venues }),
        scene("history_visit", "history", { summaries = history.summaries, venues = venues, game = visits[1] }),
        scene("history_new_table", "history", { summaries = {}, venues = venues, game = { hands = 0, net = 0 } }),
    }
end

local function tournament_end(forfeited)
    local data = load("session_end")
    data.venue = demo_gateway.venue_by_id("european_open")
    data.bought_in, data.hands, data.players = data.venue.buy_in.min, 63, data.venue.field
    data.forfeited, data.reputation_gain = forfeited, 0
    if not forfeited then
        data.placement, data.chips = TOURNAMENT_PLACE, payouts.prize(data.venue, TOURNAMENT_PLACE)
    else
        data.chips = 0
    end
    return data
end

local function staked_end()
    local data = tournament_end(false)
    local player, backer = staking.split(data.chips)
    data.bought_in, data.chips, data.backer, data.backer_share = 0, player, "ch_046", backer
    return data
end

local function empty_variants()
    local stats = load("stats")
    stats.nets, stats.metrics = {}, { hands = 0 }
    return {
        scene("stats", "stats", load("stats")),
        scene("stats_empty", "stats", stats),
        scene("hall_empty", "hall", { careers = {}, characters = {} }),
        scene("history_empty", "history", { summaries = {} }),
    }
end

local function career_variants()
    return {
        scene("welcome", "welcome", with_bankroll(load("welcome"), FRESH_BANKROLL)),
        scene("session_end", "session_end", load("session_end")),
        scene("session_end_tournament", "session_end", tournament_end(false)),
        scene("session_end_forfeit", "session_end", tournament_end(true)),
        scene("session_end_staked", "session_end", staked_end()),
        scene("stake", "stake", load("stake")),
        scene("career_over", "career_over", load("career_over")),
        scene("hall", "hall", load("hall")),
        scene("library", "library", load("library")),
        scene("character", "character", load("character", { character_id = "ch_001" })),
        scene("settings", "settings", load("settings")),
    }
end

-- The scenes carry the data of one language, so each builder takes the source of that language
-- ({ language, library, venues }, see demo_career.use) and nil builds the Spanish ones.
local function built_from(source, build)
    demo_career.use(source)
    local ok, out = pcall(build)
    demo_career.use(nil)
    assert(ok, out)
    return out
end

function gallery.scenes(source)
    return built_from(source, function()
        local groups = {
            home_variants(), venue_variants(), access_variants(), history_variants(), games_variants(),
            empty_variants(),
            career_variants(), academy_scenes.scenes(), { primitives.scene() },
        }
        return common.append({}, unpack(groups))
    end)
end

function gallery.every_character(source)
    return built_from(source, function()
        local out = {}
        for _, character in ipairs(demo_career.characters()) do
            local data = load("character", { character_id = character.id })
            out[#out + 1] = scene("character_" .. character.id, "character", data)
        end
        return out
    end)
end

function gallery.every_venue(source)
    return built_from(source, function()
        local out = {}
        for _, venue in ipairs(demo_career.venues()) do
            out[#out + 1] = venue_scene("venue_" .. venue.id, venue.id)
        end
        return out
    end)
end

function gallery.page_of(entry, t)
    if entry.page then return entry.page(t) end
    return SCREENS[entry.screen].page(entry.state, entry.data, t)
end

return gallery
