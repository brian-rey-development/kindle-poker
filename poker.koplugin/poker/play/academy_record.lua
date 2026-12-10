-- The academy progress of the player. It is read on first use, so a player who never opens the academy
-- never loads it.
local academy_record = {}

local Record = {}
Record.__index = Record

function academy_record.new(store, settings)
    return setmetatable({ store = store, settings = settings }, Record)
end

function Record:progress()
    self.saved = self.saved or self.store:load_academy(self.settings:drill_progress())
    return self.saved
end

function Record:save(progress)
    local saved, err = self.store:save_academy(progress)
    if not saved then
        return nil, err
    end
    self.saved = progress
    return true
end

return academy_record
