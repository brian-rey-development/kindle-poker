local util = require("poker/core/util")

local hall = {}

local HALL_OF_FAME_SIZE = 20

local Hall = {}
Hall.__index = Hall

function hall.new(store)
    return setmetatable({ store = store, list = store:load_hall() }, Hall)
end

function Hall:entries()
    return self.list
end

local function better(a, b)
    if a.peak_bankroll ~= b.peak_bankroll then
        return a.peak_bankroll > b.peak_bankroll
    end
    return a.hands > b.hands
end

-- The best careers first, and only the best twenty.
function hall.with(entries, summary)
    local out = util.copy(entries or {})
    out[#out + 1] = summary
    table.sort(out, better)
    while #out > HALL_OF_FAME_SIZE do
        out[#out] = nil
    end
    return out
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
    self.list = hall.with(self.list, summary)
    self.store:save_hall(self.list)
end

return hall
