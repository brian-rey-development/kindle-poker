local state = require("poker/career/state")

local news = {}

local KEPT = 8
local VISIBLE = 2
local WINDOW_DAYS = 3
local NEWSWORTHY = { invited = true, stage_up = true, venue_unlocked = true, tournament_result = true }

local function stamped(event, day)
    local out = { day = day }
    for key, value in pairs(event) do
        out[key] = value
    end
    return out
end

function news.push(current, events)
    local list = current.news
    for _, event in ipairs(events) do
        if NEWSWORTHY[event.type] then
            list = state.appended(list, stamped(event, current.day), KEPT)
        end
    end
    return state.with(current, { news = list })
end

function news.recent(current)
    local out = {}
    for index = #current.news, 1, -1 do
        local entry = current.news[index]
        if #out < VISIBLE and current.day - entry.day < WINDOW_DAYS then
            out[#out + 1] = entry
        end
    end
    return out
end

return news
