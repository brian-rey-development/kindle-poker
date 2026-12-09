local difficulty = {}

-- noise is the standard deviation of the error added to the strength reading, ranges says whose hands are
-- narrowed with ranges.estimate, and sizing says whether bet sizes follow hand strength or are arbitrary.
local SETTINGS = {
    easy = { preflop_noise = 0.06, equity_noise = 0.09, samples = 120, ranges = "none", sizing = "flat" },
    normal = { preflop_noise = 0.03, equity_noise = 0.045, samples = 250, ranges = "aggressors", sizing = "strength" },
    hard = { preflop_noise = 0.01, equity_noise = 0.012, samples = 500, ranges = "all", sizing = "strength" },
}
local DEFAULT = "normal"

function difficulty.get(name)
    return SETTINGS[name] or SETTINGS[DEFAULT]
end

return difficulty
