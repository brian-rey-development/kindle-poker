local hand_filters = {}

local ALL = "all"
local DOUBTFUL = "doubtful"
local BIG_LOSS_BLINDS = 20
local ROW_LIMIT = 60
local ORDER = { ALL, "won", "big_loss", DOUBTFUL, "saved" }
local MATCHES = {
    [ALL] = function() return true end,
    won = function(summary) return summary.net > 0 end,
    big_loss = function(summary)
        return summary.big_blind ~= nil and summary.net < 0
            and -summary.net >= BIG_LOSS_BLINDS * summary.big_blind
    end,
    [DOUBTFUL] = function(summary) return summary.flagged == true end,
    saved = function(summary) return summary.bookmarked == true end,
}

hand_filters.ALL = ALL
hand_filters.BIG_LOSS_BLINDS = BIG_LOSS_BLINDS

function hand_filters.is_known(name)
    return MATCHES[name] ~= nil
end

local function has_review_data(summaries)
    for _, summary in ipairs(summaries) do
        if summary.flagged ~= nil then return true end
    end
    return false
end

-- The doubtful filter only makes sense once some hand was reviewed.
function hand_filters.available(summaries)
    local reviewed = has_review_data(summaries)
    local out = {}
    for _, name in ipairs(ORDER) do
        if name ~= DOUBTFUL or reviewed then out[#out + 1] = name end
    end
    return out
end

-- The first `limit` summaries, newest first, that the filter keeps. The limit is ROW_LIMIT when left out.
function hand_filters.apply(summaries, name, limit)
    local out, keeps = {}, MATCHES[name]
    for _, summary in ipairs(summaries) do
        if keeps(summary) then out[#out + 1] = summary end
        if #out == (limit or ROW_LIMIT) then break end
    end
    return out
end

return hand_filters
