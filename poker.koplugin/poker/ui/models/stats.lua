local build = require("poker/ui/models/blocks")
local common = require("poker/ui/models/common")
local format = require("poker/ui/format")
local series = require("poker/ui/models/series")
local util = require("poker/core/util")

local stats = {}

local AGGRESSION_SCALE = 4
local GAP = build.GAP

function stats.initial()
    return {}
end

local function has_hands(metrics)
    return (metrics.hands or 0) > 0
end

local function value_text(metrics, key)
    return format.metric(key, has_hands(metrics) and metrics[key] or nil)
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
    return build.subhead(t(key), GAP.GROUP)
end

local function per_100_text(points, metrics)
    if not has_hands(metrics) or #points == 0 then return format.MISSING end
    return format.signed_money(points[#points] * util.PER_HUNDRED / metrics.hands)
end

local function per_100_block(t, points, metrics)
    return {
        kind = "stat", label = t("ui.stats.usd_per_100"), value = per_100_text(points, metrics),
        note = t("ui.stats.note.usd_per_100"),
    }
end

local function winning_blocks(t, data)
    local points = series.running(data.nets)
    return {
        section_header(t, "ui.stats.section.winning"),
        series.chart(t, points, { caption = "ui.stats.chart", empty = "ui.stats.chart_empty", before = GAP.CLOSE }),
        per_100_block(t, points, data.metrics),
    }
end

-- What the number means, then what is normal for it.
local function explained(t, key)
    return t("ui.stats.about." .. key) .. "\n" .. t("ui.stats.usual." .. key)
end

local function usual_bar(t, metrics, key, ratio)
    return {
        kind = "bar", label = t("ui.stats.label." .. key), value_text = value_text(metrics, key), ratio = ratio,
        note = explained(t, key),
    }
end

local function stat_block(t, metrics, key, note)
    return { kind = "stat", label = t("ui.stats.label." .. key), value = value_text(metrics, key), note = note }
end

local function playing_blocks(t, metrics)
    return {
        section_header(t, "ui.stats.section.playing"),
        usual_bar(t, metrics, "vpip", ratio_of(metrics, "vpip")),
        usual_bar(t, metrics, "pfr", ratio_of(metrics, "pfr")),
        usual_bar(t, metrics, "af", aggression_ratio(metrics)),
        stat_block(t, metrics, "wtsd", explained(t, "wtsd")),
        stat_block(t, metrics, "coach_accuracy", t("ui.stats.note.coach_accuracy")),
    }
end

function stats.page(_, data, t)
    local blocks = {
        { kind = "heading", text = t("ui.stats.title"),
            sub = t("ui.stats.sub", { hands = common.count(t, "ui.count.hands", data.metrics.hands or 0) }) },
    }
    common.append(blocks, winning_blocks(t, data), playing_blocks(t, data.metrics))
    return { id = "stats", back = true, blocks = blocks }
end

return stats
