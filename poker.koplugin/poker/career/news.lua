local util = require("poker/core/util")

local news = {}

local KEPT = 8
local VISIBLE = 2
local WINDOW_DAYS = 3
local INVITED = "invited"

function news.push(current, events)
    local list = current.news
    for _, event in ipairs(events) do
        if event.type == INVITED then
            list = util.append_capped(list, util.merge(event, { day = current.day }), KEPT)
        end
    end
    return util.merge(current, { news = list })
end

-- Older saves also hold other event types, so reading filters them out too.
function news.recent(current)
    local out = {}
    for index = #current.news, 1, -1 do
        local entry = current.news[index]
        if #out < VISIBLE and entry.type == INVITED and current.day - entry.day < WINDOW_DAYS then
            out[#out + 1] = entry
        end
    end
    return out
end

return news
