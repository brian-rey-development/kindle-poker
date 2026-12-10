local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")
local old_save = require("fixtures/career_3421de5")
local opportunity = require("poker/career/opportunity")
local play_env = require("support/play_env")
local venues = require("poker/career/venues")

local OLD_SHARD_SIZE = 10
local OLD_HANDS = 16

local function record(id)
    return { id = id, hand_number = id, run_id = 1, roster = {}, events = {} }
end

local function shard(first, last)
    local records = {}
    for id = first, last do records[#records + 1] = record(id) end
    return { version = 1, records = records }
end

-- The first release kept ten hands in each file and wrote that number in the index.
local function ten_a_file()
    local backend = memory_storage.new()
    assert(backend.save("history", { version = 1, first = 0, last = 1, size = OLD_SHARD_SIZE }))
    assert(backend.save("history_0", shard(1, OLD_SHARD_SIZE)))
    assert(backend.save("history_1", shard(OLD_SHARD_SIZE + 1, OLD_HANDS)))
    return backend
end

local function assert_opens_every_hand(store, count)
    assert.are.equal(count, #store:rows())
    for id = 1, count do assert.are.equal(id, assert(store:find(id), "hand " .. id).id) end
end

describe("a history saved with ten hands in each file", function()
    it("lists and opens every hand", function()
        assert_opens_every_hand(history_store.new(ten_a_file()), OLD_HANDS)
    end)

    it("takes new hands without losing the old ones, also after a restart", function()
        local backend = ten_a_file()
        local store = history_store.new(backend)
        for id = OLD_HANDS + 1, OLD_HANDS + 40 do assert(store:append(record(id))) end
        assert_opens_every_hand(store, OLD_HANDS + 40)
        assert_opens_every_hand(history_store.new(backend), OLD_HANDS + 40)
    end)

    it("starts over with the small files after a reset", function()
        local backend = ten_a_file()
        assert(history_store.new(backend):reset())
        local store = history_store.new(backend)
        for id = 1, OLD_HANDS do assert(store:append(record(id))) end
        assert_opens_every_hand(store, OLD_HANDS)
        assert.are.equal(3, #backend.load("history_0").records)
    end)
end)

describe("a career saved by commit 3421de5", function()
    it("loads and shows the invitation behind the news types that are no longer kept", function()
        local backend = memory_storage.new()
        assert(backend.save("career", old_save))
        local game = play_env.new_game(backend)
        assert.is_falsy(game:recovered_from_damage())
        assert.are.equal(old_save.career.hands, game:career().hands)
        local invitation, venue = opportunity.invitation(game:career(), venues.all())
        assert.is_not_nil(invitation)
        assert.are.equal("westbourne_private", venue.id)
    end)
end)
