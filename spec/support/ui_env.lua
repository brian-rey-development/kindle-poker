local drills = require("poker/coach/drills")
local gateway = require("poker/ui/gateway")
local i18n = require("poker/i18n/init")
local library = require("poker/ai/library")
local metrics = require("poker/stats/metrics")
local navigator = require("poker/ui/navigator")
local play_env = require("support/play_env")
local registry = require("poker/ui/models/registry")
local rng = require("poker/core/rng")
local ladder = require("support/ladder")
local venues = require("poker/career/venues")

local ui_env = {}

local DRILL_SEED = 7

ui_env.t = i18n.new("es")

function ui_env.gateway(game)
    return gateway.new({
        game = game, library = library, venues = venues, drills = drills, metrics = metrics, t = ui_env.t,
        new_rng = function() return rng.new(DRILL_SEED) end,
    })
end

function ui_env.navigator(api, name, args)
    local options = { screens = registry.screens(), gateway = api, t = ui_env.t, start = name, args = args }
    return assert(navigator.new(options))
end

function ui_env.page(api, name, args)
    return ui_env.navigator(api, name, args):page()
end

-- A game that has played hands at the home game and stood up, so every screen has real data to show.
function ui_env.played_game(hands)
    local game = play_env.new_game(play_env.backend(20000))
    assert(game:set_preference("coach", true))
    local run = assert(game:sit(ladder.HOME, ladder.HOME_BUY_IN))
    local policy = play_env.policy(3, "mixed")
    for _ = 1, hands do
        play_env.play_hand(run, policy)
        if run:is_over() or not run:next_hand() then break end
    end
    game:close_table(run)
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
