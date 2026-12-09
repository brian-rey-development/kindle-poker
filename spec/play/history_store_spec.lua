local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")

local SHARD_SIZE = 10
local RING_SHARDS = 50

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
        local store = filled(backend, 25)
        local before = backend.files.history_0
        store:append(record(26))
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
        local store = filled(backend, RING_SHARDS * SHARD_SIZE + 25)
        assert.is_true(shard_files(backend) <= RING_SHARDS + 1)
        assert.is_nil(backend.files.history_0)
        local oldest = store:records()[1].id
        assert.is_true(oldest > 1 and oldest <= 3 * SHARD_SIZE + 1)
        assert.are.equal(RING_SHARDS * SHARD_SIZE + 25, store:records()[#store:records()].id)
    end)

    it("skips a damaged shard and keeps the rest", function()
        local backend = memory_storage.new()
        filled(backend, 30)
        backend.files.history_1 = "garbage {"
        local ids = {}
        for _, saved in ipairs(history_store.new(backend):records()) do ids[#ids + 1] = saved.id end
        assert.are.equal(20, #ids)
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
