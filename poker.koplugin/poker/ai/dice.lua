local rng_module = require("poker/core/rng")

local dice = {}

local GAUSS_CENTER = 1.5
local GAUSS_SCALE = 2

function dice.chance(roll, probability)
    return rng_module.next_float(roll) < probability
end

function dice.pick(roll, list)
    return list[rng_module.next_int(roll, #list)]
end

-- The sum of three uniforms centred and doubled has a standard deviation of 1, close enough to a bell curve.
function dice.gauss(roll, sigma)
    local sum = rng_module.next_float(roll) + rng_module.next_float(roll) + rng_module.next_float(roll)
    return (sum - GAUSS_CENTER) * GAUSS_SCALE * sigma
end

return dice
