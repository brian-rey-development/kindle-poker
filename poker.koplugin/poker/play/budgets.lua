local ai_budget = require("poker/ai/budget")

local budgets = {}

local ADVISE_MS, REVIEW_MS = 150, 100
local DEFAULTS = { bot_ms = ai_budget.THINK_MS, advise_ms = ADVISE_MS, review_ms = REVIEW_MS }

-- The time a table may spend on a bot, on advice and on a review, from what the game was given.
function budgets.of(deps)
    local out = {}
    for key, default in pairs(DEFAULTS) do
        out[key] = deps.budgets and deps.budgets[key] or default
    end
    return out
end

return budgets
