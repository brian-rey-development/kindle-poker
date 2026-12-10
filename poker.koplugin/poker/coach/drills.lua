local best_hand = require("poker/coach/drills/best_hand")
local equity_guess = require("poker/coach/drills/equity_guess")
local pot_odds = require("poker/coach/drills/pot_odds")
local preflop_open = require("poker/coach/drills/preflop_open")
local util = require("poker/core/util")

local drills = {}

drills.KINDS = { "pot_odds", "preflop_open", "best_hand", "equity_guess" }

local GENERATORS = {
    pot_odds = pot_odds,
    preflop_open = preflop_open,
    best_hand = best_hand,
    equity_guess = equity_guess,
}

local function untranslated(key)
    return key
end

function drills.generate(kind, rng)
    local drill_kind = GENERATORS[kind]
    if not drill_kind then
        return util.fail("unknown_drill", kind)
    end
    return drill_kind.generate(rng)
end

local function has_option(drill, option_id)
    for _, option in ipairs(drill.options) do
        if option.id == option_id then
            return true
        end
    end
    return false
end

-- translate is optional. With it, hand names in the explanation come out translated, and without
-- it they stay as translation keys.
function drills.check(drill, option_id, translate)
    local drill_kind = GENERATORS[drill.kind]
    if not drill_kind then
        return util.fail("unknown_drill", drill.kind)
    end
    if not has_option(drill, option_id) then
        return util.fail("unknown_option", option_id)
    end
    return {
        correct = option_id == drill.answer,
        explain = drill_kind.explain(drill, translate or untranslated),
    }
end

return drills
