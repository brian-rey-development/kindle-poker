local hand_row = require("poker/stats/hand_row")
local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")

local SHARD_SIZE = 3
local CHUNK_HANDS = 15
local RING_HANDS = 500
local HANDS = 100
local CHUNK_NAME = "^history_rows_%d+$"

local function record(id)
    return { id = id, hand_number = id, run_id = 1, roster = {}, events = {} }
end

local function filled(backend, count)
    local store = history_store.new(backend)
    for id = 1, count do store:append(record(id)) end
    return store
end

local function names(backend, pattern)
    local out = {}
    for name in pairs(backend.files) do
        if name:find(pattern) then out[#out + 1] = name end
    end
    table.sort(out)
    return out
end

local function expected_rows(count)
    local out = {}
    for id = count, 1, -1 do out[#out + 1] = hand_row.row_of(record(id)) end
    return out
end

local function shard_reads(backend)
    local load, reads = backend.load, { count = 0 }
    backend.load = function(name)
        if name:find("^history_%d+$") then reads.count = reads.count + 1 end
        return load(name)
    end
    return reads
end

local function assert_reads_only_the_open_chunk(backend)
    local reads = shard_reads(backend)
    assert.are.same(expected_rows(HANDS), history_store.new(backend):rows())
    assert.is_true(reads.count <= CHUNK_HANDS / SHARD_SIZE + 1, "read " .. reads.count .. " shards")
end

-- Each case breaks one chunk file. The hands are untouched, so the rows must come back from them.
local BROKEN = {
    ["is garbage"] = function(backend, name) backend.files[name] = "garbage {" end,
    ["has no rows"] = function(backend, name) assert(backend.save(name, { rows = 7 })) end,
    ["holds a row that is not one"] = function(backend, name) assert(backend.save(name, { rows = { 1 } })) end,
    ["was written by another version"] = function(backend, name)
        local doc = backend.load(name)
        for _, row in ipairs(doc.rows) do row.version, row.summary.net = row.version + 1, 999 end
        assert(backend.save(name, doc))
    end,
}

describe("the index of the history", function()
    it("is written as the hands come in, so reading it opens only the newest shards", function()
        local backend = memory_storage.new()
        filled(backend, HANDS)
        assert.are.equal(math.floor((HANDS - 1) / CHUNK_HANDS), #names(backend, CHUNK_NAME))
        assert_reads_only_the_open_chunk(backend)
    end)

    it("writes each chunk once and never waits for the disk to do it", function()
        local backend = memory_storage.new()
        local save, writes = backend.save, {}
        backend.save = function(name, data, options)
            if name:find(CHUNK_NAME) then
                writes[name] = (writes[name] or 0) + 1
                assert.is_false(options.sync)
            end
            return save(name, data, options)
        end
        filled(backend, HANDS):rows()
        for name, count in pairs(writes) do assert.are.equal(1, count, name) end
    end)

    it("is built from the hands of a save that has none, and then kept", function()
        local backend = memory_storage.new()
        filled(backend, HANDS)
        for _, name in ipairs(names(backend, CHUNK_NAME)) do backend.remove(name) end
        assert.are.same(expected_rows(HANDS), history_store.new(backend):rows())
        assert_reads_only_the_open_chunk(backend)
    end)

    for label, breaks in pairs(BROKEN) do
        it("is rebuilt when a file of it " .. label, function()
            local backend = memory_storage.new()
            filled(backend, HANDS)
            breaks(backend, "history_rows_2")
            assert.are.same(expected_rows(HANDS), history_store.new(backend):rows())
            assert_reads_only_the_open_chunk(backend)
        end)
    end

    it("drops the rows of the hands the ring drops", function()
        local backend = memory_storage.new()
        local store = filled(backend, RING_HANDS + 100)
        assert.is_nil(backend.files.history_rows_0)
        local rows, records = store:rows(), store:records()
        assert.are.equal(#records, #rows)
        assert.are.equal(records[1].id, rows[#rows].summary.id)
        assert.is_true(#names(backend, CHUNK_NAME) <= math.ceil(RING_HANDS / CHUNK_HANDS) + 1)
    end)

    it("goes with the hands on a reset", function()
        local backend = memory_storage.new()
        local store = filled(backend, HANDS)
        store:reset()
        assert.are.same({}, names(backend, CHUNK_NAME))
        assert.are.same({}, store:rows())
    end)
end)

describe("a hand whose file broke after its row was saved", function()
    it("leaves the list once opening it fails", function()
        local backend = memory_storage.new()
        local store = filled(backend, HANDS)
        backend.files.history_0 = "torn {"
        assert.are.equal(HANDS, #store:rows())
        assert.is_nil(store:find(1))
        assert.are.equal(HANDS - SHARD_SIZE, #store:rows())
    end)
end)
