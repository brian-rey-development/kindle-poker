local numbers = {}

local THOUSANDS_SEPARATOR = "."
local DECIMAL_SEPARATOR = ","
local PERCENT_SCALE = 100

local function round_half_up(value)
    return math.floor(value + 0.5)
end

local function group_thousands(digits)
    local out = digits
    local count
    repeat
        out, count = out:gsub("^(%d+)(%d%d%d)", "%1" .. THOUSANDS_SEPARATOR .. "%2")
    until count == 0
    return out
end

function numbers.chips(amount)
    local rounded = round_half_up(amount)
    return (rounded < 0 and "-" or "") .. group_thousands(tostring(math.abs(rounded)))
end

function numbers.percent(ratio)
    return round_half_up(ratio * PERCENT_SCALE)
end

function numbers.big_blinds(chips, big_blind)
    local text = string.format("%.1f", chips / big_blind)
    return (text:gsub("%.", DECIMAL_SEPARATOR))
end

return numbers
