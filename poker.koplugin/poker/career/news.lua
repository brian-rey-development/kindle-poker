local util = require("poker/core/util")

local news = {}

local KEPT = 8
local VISIBLE = 2
local WINDOW_DAYS = 3
local INVITED = "invited"

function news.push(current, invitations)
    local list = current.news
    for _, invitation in ipairs(invitations) do
        list = util.append_capped(list, util.merge(invitation, { day = current.day }), KEPT)
    end
    return util.merge(current, { news = list })
end

-- Older saves also hold other event types, so only the invitations are read.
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
