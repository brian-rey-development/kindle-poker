local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")

local SHARD_SIZE = 3
local LEGACY_SHARD_SIZE = 10
local RING_HANDS = 500

local function record(id)
    return { id = id, hand_number = id, roster = {}, events = {} }
end

local function filled(backend, count)
    local store = history_store.new(backend)
    for id = 1, count do store:append(record(id)) end
    return store
end

local function shard_files(backend)
    local count = 0
    for name in pairs(backend.files) do
        if name:find("^history_%d+$") then count = count + 1 end
    end
    return count
end

describe("the history ring", function()
    it("keeps hands in order and finds them again after a restart", function()
        local backend = memory_storage.new()
        filled(backend, 35)
        local reloaded = history_store.new(backend)
        local ids = {}
        for _, saved in ipairs(reloaded:records()) do ids[#ids + 1] = saved.id end
        assert.are.equal(35, #ids)
        assert.are.equal(1, ids[1])
        assert.are.equal(35, ids[35])
    end)

    it("writes only the newest shard when a hand is added", function()
        local backend = memory_storage.new()
        local store = filled(backend, 7)
        local before = backend.files.history_0
        store:append(record(8))
        assert.are.equal(before, backend.files.history_0)
        assert.is_not_nil(backend.files.history_2)
    end)

    it("ignores a hand it already has", function()
        local backend = memory_storage.new()
        local store = filled(backend, 3)
        store:append(record(3))
        assert.are.equal(3, #store:records())
    end)

    it("drops the oldest shard files once the ring is full", function()
        local backend = memory_storage.new()
        local store = filled(backend, RING_HANDS + 25)
        assert.is_true(shard_files(backend) <= math.ceil(RING_HANDS / SHARD_SIZE) + 1)
        assert.is_nil(backend.files.history_0)
        local kept = #store:records()
        assert.is_true(kept >= RING_HANDS and kept < RING_HANDS + SHARD_SIZE)
        assert.are.equal(RING_HANDS + 25, store:records()[#store:records()].id)
    end)

    it("skips a damaged shard and keeps the rest", function()
        local backend = memory_storage.new()
        filled(backend, 30)
        backend.files.history_1 = "garbage {"
        local ids = {}
        for _, saved in ipairs(history_store.new(backend):records()) do ids[#ids + 1] = saved.id end
        assert.are.equal(30 - SHARD_SIZE, #ids)
    end)

    it("keeps reading and extending a ring that was saved with shards of ten", function()
        local backend = memory_storage.new()
        assert(backend.save("history", { version = 1, first = 0, last = 1 }))
        local function shard(from, to)
            local records = {}
            for id = from, to do records[#records + 1] = record(id) end
            return { version = 1, records = records }
        end
        assert(backend.save("history_0", shard(1, LEGACY_SHARD_SIZE)))
        assert(backend.save("history_1", shard(11, 14)))
        local store = history_store.new(backend)
        store:append(record(15))
        assert.are.equal(15, #history_store.new(backend):records())
        assert.is_nil(backend.files.history_2)
    end)

    local function counting(backend)
        local load, reads = backend.load, { count = 0 }
        backend.load = function(name)
            if name:find("^history_%d+$") then reads.count = reads.count + 1 end
            return load(name)
        end
        return reads
    end

    local function runs_of(backend, sizes)
        local store, id = history_store.new(backend), 0
        for run_id, size in ipairs(sizes) do
            for _ = 1, size do
                id = id + 1
                local saved = record(id)
                saved.run_id = run_id
                store:append(saved)
            end
        end
    end

    it("reads one run from the end and opens only the shards that hold it", function()
        local backend = memory_storage.new()
        runs_of(backend, { 30, 5 })
        local reads = counting(backend)
        local store = history_store.new(backend)
        local expected = {}
        for _, saved in ipairs(history_store.new(memory_storage.copy_of(backend)):records()) do
            if saved.run_id == 2 then table.insert(expected, 1, saved) end
        end
        reads.count = 0
        assert.are.same(expected, store:recent(2))
        assert.are.same(expected, store:recent(nil))
        assert.is_true(reads.count <= 4, "read " .. reads.count .. " shards")
        assert.are.same({}, store:recent(1))
    end)

    it("finds one hand by reading only its shard", function()
        local backend = memory_storage.new()
        filled(backend, 35)
        local reads = counting(backend)
        local store = history_store.new(backend)
        reads.count = 0
        assert.are.equal(8, store:find(8).id)
        assert.are.equal(1, reads.count)
        assert.is_nil(store:find(900))
    end)

    it("stays as it was when the index of a new shard cannot be written", function()
        local backend = memory_storage.new()
        local store = filled(backend, SHARD_SIZE)
        local save = backend.save
        backend.save = function(name, ...)
            if name == "history" then return nil, { code = "write_failed" } end
            return save(name, ...)
        end
        local saved, err = store:append(record(SHARD_SIZE + 1))
        assert.is_nil(saved)
        assert.are.equal("write_failed", err.code)
        assert.are.equal(SHARD_SIZE, #store:records())
    end)

    it("starts empty after a reset and removes every file", function()
        local backend = memory_storage.new()
        local store = filled(backend, 25)
        store:reset()
        assert.are.equal(0, shard_files(backend))
        assert.are.same({}, store:records())
        store:append(record(1))
        assert.are.equal(1, #history_store.new(backend):records())
    end)
end)
