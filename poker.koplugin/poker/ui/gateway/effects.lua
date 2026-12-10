local util = require("poker/core/util")

local effects = {}

local WELCOMED = "welcomed"
local LANGUAGE_KEY = "language"

-- A failed save leaves the game unchanged in memory, so raising lets the hub report it instead of moving on.
local function assert_saved(ok, err)
    if ok == nil and err ~= nil then error(err) end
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

function effects.build(deps)
    return util.merge(session_effects(deps), career_effects(deps))
end

return effects
