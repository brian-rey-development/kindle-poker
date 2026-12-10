local dataset = require("poker/academy/dataset")
local gateway = require("poker/ui/gateway")
local navigator = require("poker/ui/navigator")
local play_env = require("support/play_env")
local registry = require("poker/ui/models/registry")
local rng = require("poker/core/rng")
local sample = require("support/academy_sample")

-- The academy screens in every state worth looking at, built through the real gateway.
local academy_scenes = {}

local SEED = 7
local TODAY = 20000

-- options is { data = dataset, language, seed }, all optional.
function academy_scenes.gateway(game, t, options)
    options = options or {}
    local today = { day = TODAY }
    local api = gateway.new({
        game = game, t = t, language = options.language, academy = options.data or dataset.new(sample.load),
        today = function() return today.day end, new_rng = function() return rng.new(options.seed or SEED) end,
    })
    return api, today
end

function academy_scenes.open(t, name, args, options)
    local game = play_env.new_game(play_env.backend(20000))
    local api, today = academy_scenes.gateway(game, t, options)
    local nav = assert(navigator.new({ screens = registry.screens(), gateway = api, t = t, start = name, args = args }))
    return nav, game, today
end

local function scene(name, screen, args, presses)
    return {
        name = name, screen = screen,
        page = function(t)
            local nav = academy_scenes.open(t, screen, args)
            for _, id in ipairs(presses or {}) do nav:press({ id = id }) end
            return nav:page()
        end,
    }
end

local function skill(family)
    return { mode = "skill", family = family }
end

local PICKS = { "card:Ks", "card:Kd", "card:7d", "card:7c" }

local function with(presses, ...)
    local out = { unpack(presses) }
    for _, id in ipairs({ ... }) do out[#out + 1] = id end
    return out
end

local function cards_scenes()
    return {
        scene("puzzle_cards", "puzzle", skill("best_five")),
        scene("puzzle_cards_picked", "puzzle", skill("best_five"), PICKS),
        scene("puzzle_cards_right", "puzzle", skill("best_five"), with(PICKS, "card:Jc", "submit")),
        scene("puzzle_cards_wrong", "puzzle", skill("best_five"), with(PICKS, "card:2s", "submit")),
        scene("puzzle_cards_solved", "puzzle", skill("best_five"), with(PICKS, "card:2s", "submit", "solve")),
    }
end

local function other_scenes()
    return {
        scene("puzzle_compare", "puzzle", skill("hand_compare")),
        scene("puzzle_compare_right", "puzzle", skill("hand_compare"), { "opt:a" }),
        scene("puzzle_rules", "puzzle", skill("rules")),
        scene("puzzle_rules_wrong", "puzzle", skill("rules"), { "opt:b" }),
        scene("puzzle_rules_solved", "puzzle", skill("rules"), { "opt:b", "solve" }),
        scene("puzzle_seat", "puzzle", skill("positions")),
        scene("puzzle_seat_wrong", "puzzle", skill("positions"), { "seat:utg" }),
        scene("puzzle_seat_right", "puzzle", skill("positions"), { "seat:bb" }),
        scene("puzzle_pot_odds", "puzzle", skill("pot_odds")),
        scene("puzzle_preflop", "puzzle", skill("preflop_open")),
        scene("puzzle_preflop_solved", "puzzle", skill("preflop_open"), { "opt:fold", "solve" }),
        scene("puzzle_equity", "puzzle", skill("equity_guess")),
    }
end

local function page_scenes()
    return {
        scene("academy", "academy"),
        scene("practice", "practice"),
        scene("module", "module", { module = "01" }),
        scene("module_result", "module", { module = "01", score = 6, total = 10 }),
        scene("lesson_text", "lesson", { module = "01", number = 1 }),
        scene("lesson_scene", "lesson", { module = "01", number = 1 }, { "advance" }),
        scene("lesson_question", "lesson", { module = "01", number = 1 }, { "advance", "advance" }),
        scene("profile", "profile"),
    }
end

function academy_scenes.scenes()
    local out = {}
    for _, group in ipairs({ page_scenes(), cards_scenes(), other_scenes() }) do
        for _, entry in ipairs(group) do out[#out + 1] = entry end
    end
    return out
end

return academy_scenes
