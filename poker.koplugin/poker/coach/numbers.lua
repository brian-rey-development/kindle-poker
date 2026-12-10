local util = require("poker/core/util")

local numbers = {}

local PERCENT_SCALE = 100

-- The coach cannot know the language, so numbers leave it as tagged values and the translator formats them.
function numbers.chips(amount)
    return { chips = amount }
end

function numbers.pct(ratio)
    return { pct = ratio }
end

function numbers.big_blinds(chips, big_blind)
    return { bb = chips / big_blind }
end

function numbers.percent(ratio)
    return util.round(ratio * PERCENT_SCALE)
end

return numbers
