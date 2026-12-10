local rows = require("poker/ui/models/home_rows")

local venues = {}

function venues.page(data, t)
    local blocks = { { kind = "heading", text = t("ui.home.all_tables") } }
    for _, entry in ipairs(data.rows) do
        blocks[#blocks + 1] = rows.venue(t, entry)
    end
    return { id = "venues", back = true, blocks = blocks }
end

return venues
