local state = require("poker/career/state")
local util = require("poker/core/util")

local ledger = {}

local Ledger = {}
Ledger.__index = Ledger

local function new_doc(seed, stamp)
    return { career = state.new(seed, stamp), runs = 0 }
end

local function fresh_doc(self)
    local stamp, err = self.settings:next_career_stamp()
    if not stamp then
        return nil, err
    end
    return new_doc(self.seed(), stamp)
end

-- Storage that cannot be written must not stop a first launch, so the player gets a career in memory and a warning.
local function startup_doc(self)
    local fresh, err = fresh_doc(self)
    if fresh then
        return fresh
    end
    self.save_error = err
    return new_doc(self.seed(), self.settings:unsaved_career_stamp())
end

function ledger.new(store, settings, seed)
    local self = setmetatable({ store = store, settings = settings, seed = seed }, Ledger)
    local doc, damaged = store:load_career()
    self.doc, self.damaged = doc or startup_doc(self), damaged
    return self
end

function Ledger:was_damaged()
    return self.damaged
end

function Ledger:career()
    return self.doc.career
end

function Ledger:table_entry()
    return self.doc.table
end

function Ledger:last_session()
    return self.doc.last_session
end

function Ledger:next_run_id()
    return self.doc.runs + 1
end

-- Memory moves first and stays put when the file does not follow, so a play session can go on and warn.
local function write(self, changes, options)
    self.doc = util.update(self.doc, changes)
    local saved, err = self.store:save_career(self.doc, options)
    self.save_error = not saved and err or nil
    if not saved then
        return nil, err
    end
    return true
end

-- Memory moves only once the file has.
function Ledger:persist(changes)
    local previous = self.doc
    local saved, err = write(self, changes)
    if not saved then
        self.doc = previous
        return nil, err
    end
    return true
end

function Ledger:pay_copy()
    self.store:pay_copy()
end

function Ledger:commit(career_state, entry, options)
    return write(self, { career = career_state or self.doc.career, table = entry }, options)
end

-- A new career replaces the file first, so a failed save leaves the old career in place.
function Ledger:restart()
    local doc, err = fresh_doc(self)
    if not doc then
        return nil, err
    end
    local saved, save_err = self.store:save_career(doc)
    if not saved then
        return nil, save_err
    end
    self.doc, self.damaged = doc, false
    return true
end

return ledger
