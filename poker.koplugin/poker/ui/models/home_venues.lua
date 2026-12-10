local common = require("poker/ui/models/common")
local ladder = require("poker/career/ladder")
local rows = require("poker/ui/models/home_rows")

local venues = {}

function venues.page(data, t)
    local blocks = { { kind = "heading", text = t("ui.home.all_tables") } }
    for _, venue in ipairs(common.sorted_copy(data.venues, ladder.order(data.career))) do
        blocks[#blocks + 1] = rows.venue(t, data.career, venue)
    end
    return { id = "venues", back = true, blocks = blocks }
end

return venues
