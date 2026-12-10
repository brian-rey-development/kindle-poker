local common = require("poker/ui/models/common")

local stats = {}

local MAX_POINTS = 240
local ORDER = { "bb_per_100", "vpip", "pfr", "af", "wtsd", "coach_accuracy" }

function stats.initial()
    return {}
end

local function signed_decimal(value)
    if value == nil then return common.decimal(nil, 1) end
    return (value > 0 and "+" or "") .. common.decimal(value, 1)
end

local FORMATTERS = {
    bb_per_100 = signed_decimal,
    vpip = common.percent,
    pfr = common.percent,
    wtsd = common.percent,
    coach_accuracy = common.percent,
    af = function(value) return common.decimal(value, 1) end,
}

function stats.thin(series)
    if #series <= MAX_POINTS then return series end
    local out = {}
    for index = 1, MAX_POINTS do
        out[index] = series[math.floor((index - 1) * (#series - 1) / (MAX_POINTS - 1)) + 1]
    end
    return out
end

function stats.cumulative(nets)
    local out, total = {}, 0
    for index, net in ipairs(nets) do
        total = total + net
        out[index] = total
    end
    return out
end

local function chart_block(t, series)
    local last = series[#series] or 0
    local block = {
        kind = "chart", series = stats.thin(series), caption = t("ui.stats.chart"),
        last_text = common.signed_money(last), empty_text = t("ui.stats.chart_empty"), before = 6,
    }
    if #series >= 2 then
        block.max_text, block.min_text = common.signed_money(math.max(unpack(series))),
            common.signed_money(math.min(unpack(series)))
    end
    return block
end

local function stat_block(t, metrics, key)
    return {
        kind = "stat", label = t("ui.stats.label." .. key), value = FORMATTERS[key](metrics[key]),
        note = t("ui.stats.note." .. key),
    }
end

function stats.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.stats.title"),
            sub = t("ui.stats.sub", { hands = common.count(t, "ui.count.hands", data.metrics.hands or 0) }) },
        chart_block(t, data.series),
    }
    for _, key in ipairs(ORDER) do blocks[#blocks + 1] = stat_block(t, data.metrics, key) end
    return { id = "stats", back = true, blocks = blocks }
end

return stats
