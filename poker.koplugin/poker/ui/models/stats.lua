local common = require("poker/ui/models/common")

local stats = {}

local MAX_POINTS = 240
local MISSING = "-"
local PER_HUNDRED = 100
local AGGRESSION_SCALE = 4
local SECTION_GAP = 18
local CHART_GAP = 6

function stats.initial()
    return {}
end

local FORMATTERS = {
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

local function has_hands(metrics)
    return (metrics.hands or 0) > 0
end

local function value_text(metrics, key)
    if not has_hands(metrics) then return MISSING end
    return FORMATTERS[key](metrics[key])
end

local function ratio_of(metrics, key)
    if not has_hands(metrics) then return 0 end
    return metrics[key]
end

local function aggression_ratio(metrics)
    if not has_hands(metrics) then return 0 end
    return math.min(metrics.af / AGGRESSION_SCALE, 1)
end

local function section_header(t, key)
    return { kind = "text", size = "m", bold = true, text = t(key), before = SECTION_GAP, keep_next = true }
end

local function chart_block(t, series)
    local last = series[#series] or 0
    local block = {
        kind = "chart", series = stats.thin(series), caption = t("ui.stats.chart"),
        last_text = common.signed_money(last), empty_text = t("ui.stats.chart_empty"), before = CHART_GAP,
    }
    if #series >= 2 then
        block.max_text, block.min_text = common.signed_money(math.max(unpack(series))),
            common.signed_money(math.min(unpack(series)))
    end
    return block
end

local function per_100_text(series, metrics)
    if not has_hands(metrics) or #series == 0 then return MISSING end
    return common.signed_money(series[#series] * PER_HUNDRED / metrics.hands)
end

local function per_100_block(t, data)
    return {
        kind = "stat", label = t("ui.stats.usd_per_100"), value = per_100_text(data.series, data.metrics),
        note = t("ui.stats.note.usd_per_100"),
    }
end

local function winning_blocks(t, data)
    return {
        section_header(t, "ui.stats.section.winning"),
        chart_block(t, data.series),
        per_100_block(t, data),
    }
end

local function usual_bar(t, metrics, key, ratio)
    return {
        kind = "bar", label = t("ui.stats.label." .. key), value_text = value_text(metrics, key), ratio = ratio,
        note = t("ui.stats.usual." .. key),
    }
end

local function stat_block(t, metrics, key)
    return {
        kind = "stat", label = t("ui.stats.label." .. key), value = value_text(metrics, key),
        note = t("ui.stats.note." .. key),
    }
end

local function playing_blocks(t, metrics)
    return {
        section_header(t, "ui.stats.section.playing"),
        usual_bar(t, metrics, "vpip", ratio_of(metrics, "vpip")),
        usual_bar(t, metrics, "pfr", ratio_of(metrics, "pfr")),
        usual_bar(t, metrics, "af", aggression_ratio(metrics)),
        stat_block(t, metrics, "wtsd"),
        stat_block(t, metrics, "coach_accuracy"),
    }
end

local function append_all(target, extra)
    for _, block in ipairs(extra) do target[#target + 1] = block end
end

function stats.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.stats.title"),
            sub = t("ui.stats.sub", { hands = common.count(t, "ui.count.hands", data.metrics.hands or 0) }) },
    }
    append_all(blocks, winning_blocks(t, data))
    append_all(blocks, playing_blocks(t, data.metrics))
    return { id = "stats", back = true, blocks = blocks }
end

return stats
