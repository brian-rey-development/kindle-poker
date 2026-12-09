local demo_career = require("poker/ui/demo_career")
local demo_gateway = require("poker/ui/demo_gateway")
local registry = require("poker/ui/models/registry")

local gallery = {}

local SCREENS = registry.screens()
local SEVEN_FIGURES = 1000000000
local POOR_BANKROLL = 900
local FRESH_BANKROLL = 20000

local function scene(name, screen, data, args, mutate)
    local model = SCREENS[screen]
    local state = model.initial(args or {}, data)
    if mutate then state = mutate(model, state, data) end
    return { name = name, screen = screen, state = state, data = data }
end

local function load(screen, args)
    return demo_gateway.new().load(screen, args)
end

local function pressed(id)
    return function(model, state, data)
        return (model.press(state, data, id))
    end
end

local function with_bankroll(data, bankroll)
    data.career.bankroll = bankroll
    data.career.peak_bankroll = math.max(data.career.peak_bankroll, bankroll)
    return data
end

local function home_variants()
    local rich = with_bankroll(load("home"), SEVEN_FIGURES)
    rich.career.unlocked_venues = {}
    for _, venue in ipairs(rich.venues) do rich.career.unlocked_venues[venue.id] = true end
    local fresh = with_bankroll(load("home"), FRESH_BANKROLL)
    fresh.career.unlocked_venues, fresh.career.hands, fresh.career.peak_bankroll = { bar = true }, 0, FRESH_BANKROLL
    fresh.resume, fresh.days = nil, nil
    return {
        scene("home", "home", load("home")),
        scene("home_rich", "home", rich),
        scene("home_fresh", "home", fresh),
    }
end

local function venue_scene(name, venue_id, bankroll)
    local data = load("venue", { venue_id = venue_id })
    if bankroll then with_bankroll(data, bankroll) end
    return scene(name, "venue", data, { venue_id = venue_id })
end

local function venue_variants()
    return {
        venue_scene("venue_bar", "bar", FRESH_BANKROLL),
        venue_scene("venue_club", "club"),
        venue_scene("venue_casino", "casino_1_2"),
        venue_scene("venue_tournament", "torneo_casino", 90000),
        venue_scene("venue_short", "club", POOR_BANKROLL),
        venue_scene("venue_seven_figures", "mesa_alta", SEVEN_FIGURES),
    }
end

local function training_variants()
    local pot_odds = load("drill", { kind = "pot_odds" })
    local best_hand = load("drill", { kind = "best_hand" })
    return {
        scene("training", "training", load("training")),
        scene("drill_question", "drill", pot_odds, { kind = "pot_odds" }),
        scene("drill_feedback", "drill", pot_odds, { kind = "pot_odds" }, pressed("opt:fold")),
        scene("drill_best_hand", "drill", best_hand, { kind = "best_hand" }),
        scene("drill_best_hand_feedback", "drill", best_hand, { kind = "best_hand" }, pressed("opt:a")),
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

local function empty_variants()
    local stats = load("stats")
    stats.series, stats.metrics = {}, { hands = 0 }
    return {
        scene("stats", "stats", load("stats")),
        scene("stats_empty", "stats", stats),
        scene("hall_empty", "hall", { careers = {}, characters = {} }),
        scene("history_empty", "history", { summaries = {} }),
    }
end

function gallery.scenes()
    local out = {}
    local groups = {
        home_variants(), venue_variants(), training_variants(), history_variants(), empty_variants(),
        {
            scene("session_end", "session_end", load("session_end")),
            scene("career_over", "career_over", load("career_over")),
            scene("hall", "hall", load("hall")),
            scene("library", "library", load("library")),
            scene("character", "character", load("character", { character_id = "ch_004" })),
            scene("settings", "settings", load("settings")),
        },
    }
    for _, group in ipairs(groups) do
        for _, entry in ipairs(group) do out[#out + 1] = entry end
    end
    return out
end

function gallery.every_character()
    local out = {}
    for _, character in ipairs(demo_career.characters()) do
        local data = load("character", { character_id = character.id })
        out[#out + 1] = scene("character_" .. character.id, "character", data)
    end
    return out
end

function gallery.every_venue()
    local out = {}
    for _, venue in ipairs(demo_career.venues()) do
        out[#out + 1] = venue_scene("venue_" .. venue.id, venue.id)
    end
    return out
end

function gallery.page_of(entry, t)
    return SCREENS[entry.screen].page(entry.state, entry.data, t)
end

return gallery
