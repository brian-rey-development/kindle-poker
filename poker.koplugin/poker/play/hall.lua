local career = require("poker/career/career")

local hall = {}

local Hall = {}
Hall.__index = Hall

function hall.new(store)
    return setmetatable({ store = store, list = store:load_hall() }, Hall)
end

function Hall:entries()
    return self.list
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
    if holds(self.list, summary.id) then
        return
    end
    self.list = career.hall_add(self.list, summary)
    self.store:save_hall(self.list)
end

return hall
