local gen = require("support/gen")
local hand_row = require("poker/stats/hand_row")
local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")
local util = require("poker/core/util")

local RING_HANDS = 500
local POOL = 6
local HANDS_PER_RUN = 12

local function newest_first_rows(records)
    local out = {}
    for index = #records, 1, -1 do
        out[#out + 1] = hand_row.row_of(records[index])
    end
    return out
end

-- Keeps what the disk looked like after every single write or removal, which is every moment a kill can hit.
local function recording(backend)
    for _, name in ipairs({ "save", "remove" }) do
        local original = backend[name]
        backend[name] = function(...)
            local results = { original(...) }
            backend.moments[#backend.moments + 1] = memory_storage.copy_of(backend)
            return unpack(results)
        end
    end
    backend.moments = {}
    return backend
end

local Walk = {}
Walk.__index = Walk

local function new_walk(r)
    local backend = recording(memory_storage.new())
    return setmetatable({ r = r, pool = gen.hand_records(r, POOL), ring = history_store.new(backend), id = 0 }, Walk)
end

function Walk:append()
    self.id = self.id + (gen.chance(self.r, 2) and gen.int(self.r, 2, 9) or 1)
    local record = util.merge(gen.pick(self.r, self.pool),
        { id = self.id, hand_number = self.id, run_id = math.floor(self.id / HANDS_PER_RUN) })
    self.ring:append(record)
end

function Walk:reset()
    self.ring:reset()
    self.id = 0
end

-- The app dies after one of the writes of the last step and starts again from what the disk then held.
function Walk:kill()
    local moments = self.ring.backend.moments
    if #moments == 0 then return end
    self.ring = history_store.new(recording(memory_storage.copy_of(gen.pick(self.r, moments))))
end

function Walk:check(where)
    local expected = newest_first_rows(self.ring:records())
    assert.are.same(expected, self.ring:rows(), where)
    local reopened = history_store.new(memory_storage.copy_of(self.ring.backend))
    assert.are.same(expected, reopened:rows(), where .. ", reopened")
end

function Walk:step(odds)
    self.ring.backend.moments = {}
    if gen.chance(self.r, odds.reset) then
        self:reset()
    else
        self:append()
    end
    if gen.chance(self.r, odds.kill) then self:kill() end
    if gen.chance(self.r, odds.check) then self:check("after hand " .. self.id) end
end

describe("history rows", function()
    it("always match the hands, through appends, kills between writes and resets", function()
        gen.property("rows against records", { cases = 40 }, function(r, ctx)
            local walk, steps = new_walk(r), gen.int(r, 0, 90)
            ctx.case = steps .. " steps"
            for _ = 1, steps do
                walk:step({ reset = 2, kill = 12, check = 12 })
            end
            walk:check("at the end")
        end)
    end)

    it("still match once the ring drops old hands, and after a reset", function()
        gen.property("rows past the ring", { cases = 2 }, function(r, ctx)
            local walk, steps = new_walk(r), RING_HANDS + gen.int(r, 10, 90)
            ctx.case = steps .. " steps"
            for _ = 1, steps do
                walk:step({ reset = 0, kill = 3, check = 2 })
            end
            walk:check("with a full ring")
            walk:reset()
            walk:check("after the reset")
            for _ = 1, gen.int(r, 1, 40) do
                walk:append()
            end
            walk:check("on the new career")
        end)
    end)
end)
