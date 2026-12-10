local store = require("poker/play/store")
local util = require("poker/core/util")

local history_store = {}

local HISTORY_VERSION = 1
local META_NAME = "history"
local SHARD_PREFIX = "history_"
local SHARD_SIZE = 3
local RING_HANDS = 500
local MAX_SHARDS = math.ceil(RING_HANDS / SHARD_SIZE)

local History = {}
History.__index = History

local is_count = util.is_count

local function valid_record(record)
    return type(record) == "table" and is_count(record.id) and is_count(record.hand_number)
        and type(record.events) == "table" and type(record.roster) == "table"
end

local function guarded_load(backend, name)
    local ok, doc = pcall(backend.load, name)
    if ok and type(doc) == "table" and doc.version == HISTORY_VERSION then
        return doc
    end
end

-- A span wider than the ring can only come from a damaged index, and walking it could take forever.
local function valid_meta(doc)
    return doc and is_count(doc.first) and is_count(doc.last) and doc.first <= doc.last
        and doc.last - doc.first < MAX_SHARDS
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

-- The history is a ring of small files, so saving a hand writes at most three hands, never the whole ring.
function history_store.new(backend)
    local self = setmetatable({ backend = backend, tail = {} }, History)
    local meta = guarded_load(backend, META_NAME)
    if valid_meta(meta) then
        self.first, self.last = meta.first, meta.last
        self.tail = read_shard(backend, meta.last)
    end
    return self
end

local function remove_shard(self, index)
    pcall(self.backend.remove, SHARD_PREFIX .. index)
end

local function save_meta(self, first, last)
    return store.guarded_save(self.backend, META_NAME, { version = HISTORY_VERSION, first = first, last = last })
end

-- The files that exist, as an empty span when the ring has none.
local function bounds(self)
    return self.first or 0, self.last or -1
end

local function shard(self, index)
    return index == self.last and self.tail or read_shard(self.backend, index)
end

-- Memory and old files change only after the index is on disk.
local function open_shard(self, index)
    local first = self.first or index
    local kept = math.max(first, index - MAX_SHARDS + 1)
    local saved, err = save_meta(self, kept, index)
    if not saved then
        return nil, err
    end
    for dropped = first, kept - 1 do
        remove_shard(self, dropped)
    end
    self.first, self.last, self.tail, self.all = kept, index, {}, nil
    return true
end

function History:append(record)
    local last = self.tail[#self.tail]
    if last and last.id == record.id then
        return true
    end
    local index = shard_of(record.id)
    if index ~= self.last then
        local opened, err = open_shard(self, index)
        if not opened then
            return nil, err
        end
    end
    self.tail[#self.tail + 1] = record
    if self.all then
        self.all[#self.all + 1] = record
    end
    return store.guarded_save(self.backend, SHARD_PREFIX .. index,
        { version = HISTORY_VERSION, records = self.tail }, store.UNSYNCED)
end

-- Oldest first. The full ring is read the first time a screen asks for it.
function History:records()
    if not self.all then
        self.all = {}
        local first, last = bounds(self)
        for index = first, last do
            for _, record in ipairs(shard(self, index)) do
                self.all[#self.all + 1] = record
            end
        end
    end
    return self.all
end

-- The next full read starts again from the files, so a screen can give the memory back once it is done.
function History:release()
    self.all = nil
end

-- The hands of one run, newest first. It reads from the end and stops at the first hand of another run, so
-- the whole ring is never loaded. Without a run id it takes the run of the newest hand.
function History:of_run(run_id)
    local out = {}
    local first, last = bounds(self)
    for index = last, first, -1 do
        local records = shard(self, index)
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
    local index = shard_of(id)
    if not self.last or index < self.first or index > self.last then
        return nil
    end
    for _, record in ipairs(shard(self, index)) do
        if record.id == id then
            return record
        end
    end
end

function History:reset()
    local first, last = bounds(self)
    for index = first, last do
        remove_shard(self, index)
    end
    self.first, self.last, self.tail, self.all = nil, nil, {}, nil
    return store.guarded_save(self.backend, META_NAME, { version = HISTORY_VERSION, first = 0, last = 0 })
end

return history_store
