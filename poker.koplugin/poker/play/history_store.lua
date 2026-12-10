local history_index = require("poker/play/history_index")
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

-- A ring keeps the size it was written with, because the number of a file comes from the hand id.
local function size_of(meta)
    return is_count(meta.size) and meta.size > 0 and meta.size or SHARD_SIZE
end

local function shard_of(self, id)
    return math.floor((id - 1) / self.size)
end

-- The history is a ring of small files, so saving a hand writes at most three hands, never the whole ring.
function history_store.new(backend)
    local self = setmetatable({ backend = backend, tail = {}, size = SHARD_SIZE }, History)
    local meta = guarded_load(backend, META_NAME)
    if valid_meta(meta) then
        self.first, self.last, self.size = meta.first, meta.last, size_of(meta)
        self.tail = read_shard(backend, meta.last)
    end
    return self
end

local function remove_shard(self, index)
    pcall(self.backend.remove, SHARD_PREFIX .. index)
end

local function save_meta(self, first, last)
    return store.guarded_save(self.backend, META_NAME,
        { version = HISTORY_VERSION, first = first, last = last, size = self.size })
end

-- The files that exist, as an empty span when the ring has none.
local function bounds(self)
    return self.first or 0, self.last or -1
end

function History:shard(index)
    return index == self.last and self.tail or read_shard(self.backend, index)
end

-- Memory and old files change only after the new bounds are on disk.
local function open_shard(self, index)
    local first, previous = self.first or index, self.last
    local kept = math.max(first, index - math.ceil(RING_HANDS / self.size) + 1)
    -- Rows already saved for this shard would describe hands that are about to be replaced.
    history_index.forget(self.backend, index, index)
    local saved, err = save_meta(self, kept, index)
    if not saved then
        return nil, err
    end
    for dropped = first, kept - 1 do
        remove_shard(self, dropped)
    end
    history_index.drop(self.backend, first, kept)
    self.first, self.last, self.tail = kept, index, {}
    if previous then
        history_index.close(self, previous)
    end
    return true
end

function History:append(record)
    local last = self.tail[#self.tail]
    if last and last.id == record.id then
        return true
    end
    local index = shard_of(self, record.id)
    if index ~= self.last then
        local opened, err = open_shard(self, index)
        if not opened then
            return nil, err
        end
    end
    self.tail[#self.tail + 1] = record
    return store.guarded_save(self.backend, SHARD_PREFIX .. index,
        { version = HISTORY_VERSION, records = self.tail }, store.UNSYNCED)
end

-- Oldest first. It loads every shard, so whoever only needs numbers reads `rows`.
function History:records()
    local out = {}
    local first, last = bounds(self)
    for index = first, last do
        for _, record in ipairs(self:shard(index)) do
            out[#out + 1] = record
        end
    end
    return out
end

-- One row per hand, newest first, up to the first one that `wanted` turns down. Nothing older is read.
function History:rows(wanted)
    local out = {}
    if not self.last then
        return out
    end
    for chunk = history_index.chunk_of(self.last), history_index.chunk_of(self.first), -1 do
        local rows = history_index.rows(self, chunk)
        for position = #rows, 1, -1 do
            local row = rows[position]
            if shard_of(self, row.summary.id) < self.first or (wanted and not wanted(row)) then
                return out
            end
            out[#out + 1] = row
        end
    end
    return out
end

-- The rows of one run, newest first. Without a run id it takes the run of the newest hand.
function History:of_run(run_id)
    local newest = true
    return self:rows(function(row)
        if newest then
            run_id, newest = run_id or row.summary.run_id, false
        end
        return row.summary.run_id == run_id
    end)
end

function History:find(id)
    local index = shard_of(self, id)
    if not self.last or index < self.first or index > self.last then
        return nil
    end
    for _, record in ipairs(self:shard(index)) do
        if record.id == id then
            return record
        end
    end
    -- A row may still list the hand its file lost, so the rows are built again from what the file holds.
    history_index.forget(self.backend, index, index)
end

function History:reset()
    local first, last = bounds(self)
    -- The rows go first, so a kill in the middle never leaves rows that outlive their hands.
    history_index.forget(self.backend, first, last)
    for index = first, last do
        remove_shard(self, index)
    end
    self.first, self.last, self.tail, self.size = nil, nil, {}, SHARD_SIZE
    return save_meta(self, 0, 0)
end

return history_store
