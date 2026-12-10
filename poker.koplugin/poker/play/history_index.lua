local hand_row = require("poker/stats/hand_row")
local store = require("poker/play/store")
local util = require("poker/core/util")

local history_index = {}

-- The rows of the history, saved so that a screen never has to load the hands. It is only a cache: any file
-- of it that is missing or unreadable is built again from the shards of the ring.
-- One file holds the rows of a chunk of shards and is written once, when the ring moves past its last shard.
local PREFIX = "history_rows_"
local CHUNK_SHARDS = 5

function history_index.chunk_of(shard)
    return math.floor(shard / CHUNK_SHARDS)
end

local function valid_row(row)
    return type(row) == "table" and row.version == hand_row.VERSION and type(row.rivals) == "table"
        and type(row.summary) == "table" and util.is_count(row.summary.id)
end

local function load_chunk(backend, chunk)
    local ok, doc = pcall(backend.load, PREFIX .. chunk)
    if not (ok and type(doc) == "table" and type(doc.rows) == "table") then
        return nil
    end
    for _, row in ipairs(doc.rows) do
        if not valid_row(row) then
            return nil
        end
    end
    return doc.rows
end

local function build(ring, chunk)
    local rows = {}
    local first = math.max(chunk * CHUNK_SHARDS, ring.first)
    local last = math.min((chunk + 1) * CHUNK_SHARDS - 1, ring.last)
    for shard = first, last do
        for _, record in ipairs(ring:shard(shard)) do
            rows[#rows + 1] = hand_row.row_of(record)
        end
    end
    return rows
end

-- A save that fails costs nothing but building the rows again.
local function write(ring, chunk)
    local rows = build(ring, chunk)
    store.guarded_save(ring.backend, PREFIX .. chunk, { rows = rows }, store.UNSYNCED)
    return rows
end

-- Oldest first. The chunk of the newest shard still grows, so it is never saved nor read from a file.
function history_index.rows(ring, chunk)
    if chunk == history_index.chunk_of(ring.last) then
        return build(ring, chunk)
    end
    return load_chunk(ring.backend, chunk) or write(ring, chunk)
end

-- Saves the chunk of `shard` if the ring has just moved past it, so that no screen has to.
function history_index.close(ring, shard)
    local chunk = history_index.chunk_of(shard)
    if chunk < history_index.chunk_of(ring.last) then
        write(ring, chunk)
    end
end

local function remove_chunks(backend, first, last)
    for chunk = first, last do
        pcall(backend.remove, PREFIX .. chunk)
    end
end

-- Removes every file with rows of the shards from `first` to `last`.
function history_index.forget(backend, first, last)
    remove_chunks(backend, history_index.chunk_of(first), history_index.chunk_of(last))
end

-- Removes the files left with no shard once the ring starts at `kept` instead of `first`.
function history_index.drop(backend, first, kept)
    remove_chunks(backend, history_index.chunk_of(first), history_index.chunk_of(kept) - 1)
end

return history_index
