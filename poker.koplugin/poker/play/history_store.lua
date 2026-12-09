local history_store = {}

local VERSION = 1
local META_NAME = "history"
local SHARD_PREFIX = "history_"
local SHARD_SIZE = 10
local MAX_SHARDS = 50

local History = {}
History.__index = History

local function is_count(value)
    return type(value) == "number" and value >= 0 and value == math.floor(value)
end

local function valid_record(record)
    return type(record) == "table" and is_count(record.id) and is_count(record.hand_number)
        and type(record.events) == "table" and type(record.roster) == "table"
end

local function guarded_load(backend, name)
    local ok, doc = pcall(backend.load, name)
    if ok and type(doc) == "table" and doc.version == VERSION then
        return doc
    end
end

local function guarded_save(backend, name, doc)
    local ok, saved, err = pcall(backend.save, name, doc)
    if not ok then
        return nil, { code = "save_failed", detail = saved }
    end
    return saved, err
end

local function valid_meta(doc)
    return doc and is_count(doc.first) and is_count(doc.last) and doc.first <= doc.last
end

local function read_shard(backend, index)
    local doc = guarded_load(backend, SHARD_PREFIX .. index)
    local records = {}
    for _, record in ipairs(doc and type(doc.records) == "table" and doc.records or {}) do
        if valid_record(record) then
            records[#records + 1] = record
        end
    end
    return records
end

local function shard_of(id)
    return math.floor((id - 1) / SHARD_SIZE)
end

-- The history is a ring of small files, so saving a hand writes about ten hands and never the whole ring.
function history_store.new(backend)
    local self = setmetatable({ backend = backend, tail = {} }, History)
    local meta = guarded_load(backend, META_NAME)
    if valid_meta(meta) then
        self.first, self.last = meta.first, meta.last
        self.tail = read_shard(backend, meta.last)
    end
    return self
end

function History:remove_shard(index)
    if self.backend.remove then
        pcall(self.backend.remove, SHARD_PREFIX .. index)
    end
end

function History:save_meta()
    return guarded_save(self.backend, META_NAME, { version = VERSION, first = self.first, last = self.last })
end

function History:open_shard(index)
    self.tail, self.last = {}, index
    self.first = self.first or index
    while self.last - self.first >= MAX_SHARDS do
        self:remove_shard(self.first)
        self.first = self.first + 1
    end
    self.all = nil
    return self:save_meta()
end

function History:append(record)
    local last = self.tail[#self.tail]
    if last and last.id == record.id then
        return true
    end
    local index = shard_of(record.id)
    if index ~= self.last then
        self:open_shard(index)
    end
    self.tail[#self.tail + 1] = record
    if self.all then
        self.all[#self.all + 1] = record
    end
    return guarded_save(self.backend, SHARD_PREFIX .. index, { version = VERSION, records = self.tail })
end

-- Oldest first. The full ring is read the first time a screen asks for it.
function History:records()
    if not self.all then
        self.all = {}
        for index = self.first or 0, self.last or -1 do
            for _, record in ipairs(index == self.last and self.tail or read_shard(self.backend, index)) do
                self.all[#self.all + 1] = record
            end
        end
    end
    return self.all
end

function History:reset()
    for index = self.first or 0, self.last or -1 do
        self:remove_shard(index)
    end
    self.first, self.last, self.tail, self.all = nil, nil, {}, nil
    return guarded_save(self.backend, META_NAME, { version = VERSION, first = 0, last = 0 })
end

return history_store
