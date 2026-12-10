local history_store = {}

local VERSION = 1
local META_NAME = "history"
local SHARD_PREFIX = "history_"
local SHARD_SIZE = 3
local LEGACY_SHARD_SIZE = 10
local RING_HANDS = 500
local UNSYNCED = { sync = false }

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

local function guarded_save(backend, name, doc, options)
    local ok, saved, err = pcall(backend.save, name, doc, options)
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

function History:shard_of(id)
    return math.floor((id - 1) / self.size)
end

function History:max_shards()
    return math.ceil(RING_HANDS / self.size)
end

-- The history is a ring of small files, so saving a hand writes at most three hands, never the whole ring.
-- A ring saved with a larger shard size keeps its size, because shard numbers come from the hand id.
function history_store.new(backend)
    local self = setmetatable({ backend = backend, tail = {}, size = SHARD_SIZE }, History)
    local meta = guarded_load(backend, META_NAME)
    if valid_meta(meta) then
        self.first, self.last = meta.first, meta.last
        self.size = is_count(meta.size) and meta.size > 0 and meta.size or LEGACY_SHARD_SIZE
        self.tail = read_shard(backend, meta.last)
    end
    return self
end

function History:remove_shard(index)
    if self.backend.remove then
        pcall(self.backend.remove, SHARD_PREFIX .. index)
    end
end

function History:save_meta(first, last)
    return guarded_save(self.backend, META_NAME, { version = VERSION, first = first, last = last, size = self.size })
end

-- Memory and old files change only after the index is on disk.
function History:open_shard(index)
    local first = self.first or index
    local kept = math.max(first, index - self:max_shards() + 1)
    local saved, err = self:save_meta(kept, index)
    if not saved then
        return nil, err
    end
    for dropped = first, kept - 1 do
        self:remove_shard(dropped)
    end
    self.first, self.last, self.tail, self.all = kept, index, {}, nil
    return true
end

function History:append(record)
    local last = self.tail[#self.tail]
    if last and last.id == record.id then
        return true
    end
    local index = self:shard_of(record.id)
    if index ~= self.last then
        local opened, err = self:open_shard(index)
        if not opened then
            return nil, err
        end
    end
    self.tail[#self.tail + 1] = record
    if self.all then
        self.all[#self.all + 1] = record
    end
    return guarded_save(self.backend, SHARD_PREFIX .. index, { version = VERSION, records = self.tail }, UNSYNCED)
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

function History:shard(index)
    return index == self.last and self.tail or read_shard(self.backend, index)
end

-- The hands of one run, newest first. It reads from the end and stops at the first hand of another run, so
-- the whole ring is never loaded. Without a run id it takes the run of the newest hand.
function History:recent(run_id)
    local out = {}
    for index = self.last or -1, self.first or 0, -1 do
        local records = self:shard(index)
        for position = #records, 1, -1 do
            local record = records[position]
            if #out == 0 then run_id = run_id or record.run_id end
            if record.run_id ~= run_id then return out end
            out[#out + 1] = record
        end
    end
    return out
end

function History:find(id)
    local index = self:shard_of(id)
    if not self.last or index < self.first or index > self.last then
        return nil
    end
    for _, record in ipairs(self:shard(index)) do
        if record.id == id then
            return record
        end
    end
end

function History:reset()
    for index = self.first or 0, self.last or -1 do
        self:remove_shard(index)
    end
    self.first, self.last, self.tail, self.all, self.size = nil, nil, {}, nil, SHARD_SIZE
    return guarded_save(self.backend, META_NAME, { version = VERSION, first = 0, last = 0, size = SHARD_SIZE })
end

return history_store
