local format = require("poker/ui/format")

local series = {}

local MAX_POINTS = 240
local MIN_POINTS_FOR_RANGE = 2

function series.running(nets, opening)
    local out, total = {}, opening or 0
    if opening then out[1] = opening end
    for _, net in ipairs(nets) do
        total = total + net
        out[#out + 1] = total
    end
    return out
end

function series.thin(points)
    if #points <= MAX_POINTS then return points end
    local out = {}
    for index = 1, MAX_POINTS do
        out[index] = points[math.floor((index - 1) * (#points - 1) / (MAX_POINTS - 1)) + 1]
    end
    return out
end

local function extremes(points)
    local low, high = points[1], points[1]
    for _, point in ipairs(points) do
        low, high = math.min(low, point), math.max(high, point)
    end
    return low, high
end

function series.chart(t, points, spec)
    local block = {
        kind = "chart", series = series.thin(points), caption = t(spec.caption),
        last_text = format.signed_money(points[#points] or 0), empty_text = spec.empty and t(spec.empty) or "",
        before = spec.before,
    }
    if #points >= MIN_POINTS_FOR_RANGE then
        local low, high = extremes(points)
        block.min_text, block.max_text = format.signed_money(low), format.signed_money(high)
    end
    return block
end

return series
