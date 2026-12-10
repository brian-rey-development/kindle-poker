local history_store = require("poker/play/history_store")
local metrics = require("poker/stats/metrics")
local util = require("poker/core/util")

local hand_history = {}

local History = {}
History.__index = History

local function list_of(set)
    local out = {}
    for item in pairs(set) do
        out[#out + 1] = item
    end
    return out
end

function hand_history.new(store, backend)
    return setmetatable({
        store = store, ring = history_store.new(backend), bookmarks = util.set_of(store:load_bookmarks()),
    }, History)
end

function History:append(record)
    return self.ring:append(record)
end

-- Newest first.
function History:records()
    local out, records = {}, self.ring:records()
    for index = #records, 1, -1 do
        out[#out + 1] = records[index]
    end
    return out
end

-- Newest first, like `records`.
function History:rows()
    return self.ring:rows()
end

function History:of_run(run_id)
    return self.ring:of_run(run_id)
end

function History:find(id)
    return self.ring:find(id)
end

function History:observed(character_id)
    return metrics.observed(self.ring:rows(), character_id)
end

function History:is_bookmarked(id)
    return self.bookmarks[id] == true
end

-- A failed save leaves the bookmarks as they were.
function History:toggle_bookmark(id)
    local toggled = util.copy(self.bookmarks)
    toggled[id] = (not toggled[id]) or nil
    local saved, err = self.store:save_bookmarks(list_of(toggled))
    if not saved then
        return nil, err
    end
    self.bookmarks = toggled
    return toggled[id] == true
end

function History:reset()
    self.ring:reset()
    self.bookmarks = {}
    self.store:save_bookmarks({})
end

return hand_history
