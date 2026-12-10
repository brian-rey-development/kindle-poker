local academy_sample = require("support/academy_sample")
local dataset = require("poker/academy/dataset")
local demo_strings = require("support/demo/strings")
local format = require("poker/ui/format")
local gateway = require("poker/ui/gateway")
local i18n = require("poker/i18n/init")
local library = require("poker/ai/library")
local live_source = require("poker/ui/live_source")
local metrics = require("poker/stats/metrics")
local navigator = require("poker/ui/navigator")
local play_env = require("support/play_env")
local presenter = require("poker/ui/presenter")
local pseudo = require("support/demo/pseudo")
local registry = require("poker/ui/models/registry")
local rng = require("poker/core/rng")
local ladder = require("support/ladder")
local venues = require("poker/career/venues")

local ui_env = {}

local EXERCISE_SEED = 7
local TODAY = 20000
local TABLE_SEED = 21
local PLAY_SEED = 3
local DEFAULT_HANDS = 6

ui_env.PSEUDO = "pseudo"

local function environment(lang)
    local pseudo_locale = lang == ui_env.PSEUDO
    local language = pseudo_locale and i18n.GAME_LANGUAGE or lang
    local t = i18n.new(language, demo_strings[language])
    local env = {
        name = lang, language = language, t = pseudo_locale and pseudo.translator(t) or t,
        library = pseudo_locale and pseudo.library(library) or library,
        venues = pseudo_locale and pseudo.venues(venues) or venues,
    }
    env.source = { language = language, library = env.library, venues = env.venues }

    function env.gateway(game)
        return gateway.new({
            game = game, library = env.library, venues = env.venues, metrics = metrics, t = env.t,
            language = language, new_rng = function() return rng.new(EXERCISE_SEED) end,
            academy = dataset.new(academy_sample.load), today = function() return TODAY end,
        })
    end

    function env.navigator(api, name, args)
        local options = { screens = registry.screens(), gateway = api, t = env.t, start = name, args = args }
        return assert(navigator.new(options))
    end

    function env.page(api, name, args)
        return env.navigator(api, name, args):page()
    end

    return env
end

-- "es", "en" or ui_env.PSEUDO, which is Spanish with every translated text inside markers. The number formats
-- are global, so this switches them, and ui_env.reset puts Spanish back.
function ui_env.for_language(lang)
    format.set_language(lang == ui_env.PSEUDO and i18n.GAME_LANGUAGE or lang)
    return environment(lang)
end

function ui_env.reset()
    format.set_language(i18n.GAME_LANGUAGE)
end

local default = environment(i18n.GAME_LANGUAGE)

ui_env.t, ui_env.gateway, ui_env.navigator, ui_env.page = default.t, default.gateway, default.navigator, default.page

-- The table models of whole live hands at the home game, one per frame the table paints.
function ui_env.table_models(env, hands)
    local game = play_env.new_game(play_env.backend(20000))
    local run = assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
    local source = live_source.new(run, function() return true end)
    local policy = play_env.policy(TABLE_SEED, "mixed")
    local models = {}
    local function snapshot(frame)
        local advised = frame.turn.advice_pending and source:advise(frame) or frame
        models[#models + 1] = presenter.table_model(advised.session, advised.state,
            { t = env.t, coach = true, amounts = "money" }, advised.turn)
    end
    for _ = 1, hands or DEFAULT_HANDS do
        local frame = source:open()
        snapshot(frame)
        while frame.state.to_act ~= nil do
            frame = frame.turn.legal and source:human_act(policy.choose(frame.turn.legal)) or source:advance()
            snapshot(frame)
        end
        if not source:next_hand() then break end
    end
    return models
end

-- Plays up to hands hands at the home game and stands up, and gives back the run id of the session.
function ui_env.stand_up(game, hands)
    local run = assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
    local policy = play_env.policy(PLAY_SEED, "mixed")
    for _ = 1, hands do
        play_env.play_hand(run, policy)
        if run:is_over() or not run:next_hand() then break end
    end
    game:close_table(run)
    return run.run_id
end

-- A game that has played hands at the home game and stood up, so every screen has real data to show.
function ui_env.played_game(hands)
    local game = play_env.new_game(play_env.backend(20000))
    assert(game:set_preference("coach", true))
    ui_env.stand_up(game, hands)
    return game
end

-- Every string and key a page carries, for scanning.
function ui_env.flatten(value, out)
    out = out or { texts = {}, keys = {} }
    if type(value) == "string" then
        out.texts[#out.texts + 1] = value
    elseif type(value) == "table" then
        for key, child in pairs(value) do
            if type(key) == "string" then out.keys[key] = true end
            ui_env.flatten(child, out)
        end
    end
    return out
end

return ui_env
