local difficulty = {}

-- noise is the standard deviation of the error added to each strength reading. ranges says whose hands are
-- narrowed with ranges.estimate and attention how often the bot bothers to do it. sizing says whether bet
-- sizes follow hand strength or are arbitrary.
local SETTINGS = {
    easy = {
        preflop_noise = 0.06, equity_noise = 0.09, samples = 120, ranges = "none", attention = 0, sizing = "flat",
    },
    normal = {
        preflop_noise = 0.03, equity_noise = 0.06, samples = 250, ranges = "aggressors", attention = 0.5,
        sizing = "strength",
    },
    hard = {
        preflop_noise = 0.01, equity_noise = 0.012, samples = 500, ranges = "all", attention = 1,
        sizing = "strength",
    },
}
local DEFAULT = "normal"

function difficulty.get(name)
    return SETTINGS[name] or SETTINGS[DEFAULT]
end

return difficulty
