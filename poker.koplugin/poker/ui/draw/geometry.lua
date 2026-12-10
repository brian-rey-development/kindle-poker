local geometry = {}

local HALVES = 2

function geometry.half(value)
    return math.floor(value / HALVES)
end

-- The offset that centres a span of size inner inside a span of size outer.
function geometry.centered(outer, inner)
    return geometry.half(outer - inner)
end

return geometry
