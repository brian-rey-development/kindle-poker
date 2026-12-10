local career = require("poker/career/career")

local hall = {}

local Hall = {}
Hall.__index = Hall

function hall.new(store)
    return setmetatable({ store = store, entries = store:load_hall() }, Hall)
end

local function holds(entries, id)
    for _, entry in ipairs(entries) do
        if entry.id == id then
            return true
        end
    end
    return false
end

-- A career enters the hall once, however many times the game archives it.
function Hall:add(summary)
    if holds(self.entries, summary.id) then
        return
    end
    self.entries = career.hall_add(self.entries, summary)
    self.store:save_hall(self.entries)
end

return hall
