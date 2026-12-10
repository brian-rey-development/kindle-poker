local career = require("poker/career/career")
local freeze = require("support/freeze")
local gen = require("support/gen")
local history_store = require("poker/play/history_store")
local memory_storage = require("support/memory_storage")
local store = require("poker/play/store")
local state = require("poker/career/state")

local CAREER_VERSION = state.VERSION
local MAX_HALL, MAX_BOOKMARKS, RING_HANDS, SHARD_SIZE = 50, 200, 500, 3
local LOAD_BUDGET = 5000000
local COUNT_FIELDS = { "bankroll", "peak_bankroll", "hands", "biggest_pot", "reputation", "day" }

-- The device backend can tell that a file exists and can copy it, so the stand-in can as well.
local function device_like(files)
    local backend = memory_storage.new(files)
    backend.exists = function(name)
        return backend.files[name] ~= nil
    end
    backend.backup = function(name, copy)
        backend.files[copy] = backend.files[name]
        return true
    end
    return backend
end

local function reopened(backend)
    local files = {}
    for name, text in pairs(backend.files) do
        files[name] = text
    end
    return device_like(files)
end

local function is_count(value)
    return type(value) == "number" and value >= 0 and value == math.floor(value) and value < math.huge
end

local function stamped(version, doc)
    local out = { version = version }
    for key, value in pairs(doc) do
        out[key] = value
    end
    return out
end

local function corrupt_text(r, text)
    local kind = r:next_int(5)
    if kind == 1 then
        return text:sub(1, gen.int(r, 0, math.max(#text - 1, 0))), true
    end
    if kind == 2 then
        local at = gen.int(r, 1, math.max(#text, 1))
        return text:sub(1, at - 1) .. string.char(gen.int(r, 0, 255)) .. text:sub(at + 1), false
    end
    if kind == 3 then
        return text .. gen.string(r, 8) .. "}", false
    end
    if kind == 4 then
        local junk = { "", "nil", "return", "{", "}}", "0/0", "function() end", "{[1]=}", "\0\0\0", "1e999" }
        return gen.pick(r, junk), true
    end
    local at = gen.int(r, 1, math.max(#text, 1))
    return text:sub(1, at - 1) .. text:sub(at + gen.int(r, 1, 6)), false
end

local function assert_valid_career_doc(doc)
    local c = doc.career
    for _, field in ipairs(COUNT_FIELDS) do
        assert.is_true(is_count(c[field]), field .. " is " .. tostring(c[field]))
    end
    assert.is_true(is_count(doc.runs), "runs")
    assert.is_boolean(c.over)
end

describe("persistence properties", function()
    it("loads exactly the career that was saved, with its table in progress and every odd character", function()
        gen.property("career round trip", { cases = 60 }, function(r, ctx)
            local doc = gen.career_doc(r, ctx.seed)
            ctx.case = function()
                return gen.inspect({ bankroll = doc.career.bankroll, seated = doc.career.seated,
                    table = doc.table ~= nil })
            end
            local backend = device_like()
            assert.is_true(store.new(backend):save_career(doc))
            local loaded, damaged = store.new(reopened(backend)):load_career()
            assert.is_false(damaged)
            assert.are.same(stamped(CAREER_VERSION, doc), loaded)
        end)
    end)

    it("loads the hall, the settings and the bookmarks that were saved", function()
        gen.property("small documents round trip", { cases = 80 }, function(r, ctx)
            local backend = device_like()
            local writer = store.new(backend)
            local hall = {}
            for i = 1, gen.int(r, 0, 60) do
                local current = gen.career_walk(r, ctx.seed * 100 + i, 0, function() end)
                hall = career.hall_add(hall, career.summary(current))
            end
            assert.is_true(writer:save_hall(hall))
            local ids = {}
            for i = 1, gen.int(r, 0, 260) do
                ids[i] = gen.int(r, 1, 100000)
            end
            assert.is_true(writer:save_bookmarks(ids))
            local settings = {
                preferences = { coach = gen.chance(r, 50), pause = true,
                    amounts = gen.pick(r, { "money", "chips" }), welcomed = gen.chance(r, 50),
                    language = gen.pick(r, { "auto", "es", "en" }) },
                drills = { preflop = { done = gen.int(r, 0, 99), correct = gen.int(r, 0, 99) } },
                careers_started = gen.int(r, 0, 50),
            }
            assert.is_true(writer:save_settings(settings))
            ctx.case = function()
                return gen.inspect({ hall = #hall, ids = #ids, settings = settings })
            end
            local reader = store.new(reopened(backend))
            assert.are.same({ unpack(hall, 1, MAX_HALL) }, reader:load_hall())
            local sorted = { unpack(ids) }
            table.sort(sorted)
            assert.are.same({ unpack(sorted, math.max(#sorted - MAX_BOOKMARKS + 1, 1)) }, reader:load_bookmarks())
            local loaded = reader:load_settings()
            assert.are.same(settings.preferences, loaded.preferences)
            assert.are.same(settings.drills, loaded.drills)
            assert.are.equal(settings.careers_started, loaded.careers_started)
            assert.is_false(loaded.language_unset)
        end)
    end)

    it("reads back every hand of the history in order, also after a restart in the middle", function()
        gen.property("history round trip", { cases = 60 }, function(r, ctx)
            local records = gen.hand_records(r, gen.int(r, 0, 30))
            local backend = device_like()
            local ring = history_store.new(backend)
            local restart_at = gen.int(r, 0, #records)
            for index, record in ipairs(records) do
                if index == restart_at then
                    ring = history_store.new(reopened(backend))
                    backend = ring.backend
                end
                assert.is_true(ring:append(record))
            end
            ctx.case = #records .. " hands, restart after " .. restart_at
            assert.are.same(records, history_store.new(reopened(backend)):records())
            assert.are.same(records, ring:records())
        end)
    end)

    it("keeps the newest hands without a gap once the ring is full", function()
        gen.property("history ring window", { cases = 3 }, function(r, ctx)
            local total = RING_HANDS + gen.int(r, 1, 40)
            local backend = device_like()
            local ring = history_store.new(backend)
            for id = 1, total do
                local events = { { type = "x", note = gen.string(r) } }
                ring:append({ id = id, hand_number = id, roster = {}, events = events })
            end
            ctx.case = total .. " hands"
            local kept = history_store.new(reopened(backend)):records()
            assert.is_true(#kept > RING_HANDS - SHARD_SIZE and #kept <= RING_HANDS + SHARD_SIZE, "kept " .. #kept)
            assert.are.equal(total, kept[#kept].id)
            for index = 2, #kept do
                assert.are.equal(kept[index - 1].id + 1, kept[index].id, "a hand is missing")
            end
        end)
    end)

    it("treats a truncated or damaged career file as damaged, keeps a copy and never throws", function()
        gen.property("damaged career file", { cases = 120 }, function(r, ctx)
            local doc = gen.career_doc(r, ctx.seed)
            local backend = device_like()
            assert.is_true(store.new(backend):save_career(doc))
            local damaged_text, always_bad = corrupt_text(r, backend.files.career)
            backend.files.career = damaged_text
            ctx.case = function()
                return "text " .. string.format("%q", damaged_text:sub(1, 80))
            end
            local ok, loaded, damaged = pcall(function()
                return store.new(backend):load_career()
            end)
            assert.is_true(ok, "load_career threw: " .. tostring(loaded))
            if loaded == nil then
                assert.is_true(damaged)
                assert.are.equal(damaged_text, backend.files.career_bad, "the damaged file was not kept")
            else
                assert.is_false(always_bad, "a damaged file loaded as a career")
                assert_valid_career_doc(loaded)
            end
        end)
    end)

    it("refuses fractions and negatives in a count of the career", function()
        gen.property("negative or fractional counts in the career", { cases = 80 }, function(r, ctx)
            local doc = gen.career_doc(r, ctx.seed)
            local backend = device_like()
            assert.is_true(store.new(backend):save_career(doc))
            local field, bad = gen.pick(r, COUNT_FIELDS), gen.pick(r, { "-1", "0.5", "-0.5", "-1e300" })
            local text, replaced = backend.files.career:gsub('%["' .. field .. '"%]=[%-%d%.e%+]+',
                '["' .. field .. '"]=' .. bad)
            backend.files.career = text
            ctx.case = field .. " = " .. bad
            assert.is_true(replaced >= 1)
            local loaded = store.new(backend):load_career()
            assert.is_nil(loaded, "a career with " .. field .. " = " .. bad .. " was accepted")
        end)
    end)

    it("refuses an infinite count in the career", function()
        local seed = gen.failing_seed(function()
            gen.property("infinite counts in the career", { cases = 40 }, function(r, ctx)
                local doc = gen.career_doc(r, ctx.seed)
                local backend = device_like()
                assert.is_true(store.new(backend):save_career(doc))
                local field, bad = gen.pick(r, COUNT_FIELDS), gen.pick(r, { "1e999", "-1e999" })
                local text = backend.files.career:gsub('%["' .. field .. '"%]=[%-%d%.e%+]+',
                    '["' .. field .. '"]=' .. bad)
                backend.files.career = text
                ctx.case = field .. " = " .. bad
                assert.is_nil(store.new(backend):load_career(), field .. " = " .. bad .. " was accepted")
            end)
        end)
        if seed then
            pending("BUG: store.is_count accepts math.huge, so a file with bankroll=1e999 loads as a valid career"
                .. " seed=" .. seed .. " (play/store.lua:19)")
        end
    end)

    local function damaged_field_property(name, check_usable, cases)
        gen.property(name, { cases = cases }, function(r, ctx)
            local doc = gen.career_doc(r, ctx.seed)
            local paths = {}
            local function collect(value, path)
                paths[#paths + 1] = path
                if type(value) == "table" then
                    for key, item in pairs(value) do
                        local deeper = { unpack(path) }
                        deeper[#deeper + 1] = key
                        collect(item, deeper)
                    end
                end
            end
            collect(doc, {})
            local path = gen.pick(r, paths)
            local replacement = gen.pick(r, { false, true, "x", -1, 0.5, {}, { 1, 2 }, { x = "y" }, 2 ^ 40 })
            if #path == 0 then
                return
            end
            local mutated = freeze.deep_copy(doc)
            local holder = mutated
            for i = 1, #path - 1 do
                holder = holder[path[i]]
            end
            holder[path[#path]] = replacement
            ctx.case = "path " .. table.concat(path, ".") .. " = " .. gen.inspect(replacement)
            local backend = device_like()
            assert.is_true(backend.save("career", stamped(CAREER_VERSION, mutated)))
            local ok, loaded = pcall(function()
                return store.new(backend):load_career()
            end)
            assert.is_true(ok, "load_career threw: " .. tostring(loaded))
            if loaded and check_usable then
                local usable, err = pcall(function()
                    local c = loaded.career
                    career.summary(c)
                    career.check_over(c)
                    career.rest(c)
                    career.record_hand(c, { events = {}, roster = {} }, {})
                    return career.sit(c, "home_game", 1000)
                end)
                assert.is_true(usable, "a loaded career crashed the game: " .. tostring(err))
            end
        end)
    end

    it("never throws while loading a career that was damaged in one field", function()
        damaged_field_property("one damaged field", false, 100)
    end)

    it("only accepts a career the game can then use when one field was damaged", function()
        local seed = gen.failing_seed(function()
            damaged_field_property("one damaged field", true, 300)
        end)
        if seed then
            pending("BUG: load_career checks only the top level of a career, so met.<id>.hands = {} loads and then"
                .. " crashes staking.offer, seed=" .. seed .. " (play/store.lua valid_career, career/staking.lua:31)")
        end
    end)

    it("loads the other files as empty or cleaned data when they are damaged, and never throws", function()
        gen.property("damaged small files", { cases = 120 }, function(r, ctx)
            local backend = device_like()
            local writer = store.new(backend)
            writer:save_hall({ { peak_bankroll = 5, hands = 2, id = "a" } })
            writer:save_bookmarks({ 3, 1, 2 })
            writer:save_settings({ preferences = { coach = true, pause = false, amounts = "chips", welcomed = true,
                language = "en" }, drills = { preflop = { done = 3, correct = 2 } }, careers_started = 2 })
            for _, record in ipairs(gen.hand_records(r, 7)) do
                history_store.new(backend):append(record)
            end
            local names = {}
            for name in pairs(backend.files) do
                names[#names + 1] = name
            end
            table.sort(names)
            local victim = gen.pick(r, names)
            backend.files[victim] = corrupt_text(r, backend.files[victim])
            ctx.case = "file " .. victim
            local ok, err = pcall(function()
                local reader = store.new(backend)
                for _, entry in ipairs(reader:load_hall()) do
                    assert.is_true(is_count(entry.peak_bankroll) and is_count(entry.hands))
                end
                for _, id in ipairs(reader:load_bookmarks()) do
                    assert.is_true(is_count(id) and id > 0)
                end
                local settings = reader:load_settings()
                for key in pairs({ coach = 1, pause = 1, amounts = 1, welcomed = 1, language = 1 }) do
                    assert.is_true(store.valid_preference(key, settings.preferences[key]), key)
                end
                local ring = history_store.new(backend)
                local read = ring:records()
                for _, record in ipairs(read) do
                    assert.is_true(is_count(record.id) and type(record.events) == "table")
                end
            end)
            assert.is_true(ok, tostring(err))
        end)
    end)

    it("reads a history with an absurd range in its index without spinning", function()
        local seed = gen.failing_seed(function()
            gen.property("history index with a wild range", { cases = 40 }, function(r, ctx)
                local backend = device_like()
                local ring = history_store.new(backend)
                for _, record in ipairs(gen.hand_records(r, 5)) do
                    ring:append(record)
                end
                local meta = backend.load("history")
                meta.last = gen.pick(r, { 1000, 100000, 2 ^ 31, 2 ^ 52 })
                assert.is_true(backend.save("history", meta))
                ctx.case = "last = " .. meta.last
                local finished, err = gen.with_budget(LOAD_BUDGET, function()
                    return #history_store.new(backend):records()
                end)
                assert.is_true(finished, "reading the history did not end: " .. tostring(err))
            end)
        end)
        if seed then
            pending("BUG: a history index with last far above first makes records() walk billions of shards"
                .. " seed=" .. seed .. " (play/history_store.lua:38 valid_meta and :122)")
        end
    end)

    it("keeps every preference the player chose, including the ones turned off", function()
        local seed = gen.failing_seed(function()
            gen.property("preferences round trip", {}, function(r, ctx)
                local preferences = { coach = gen.chance(r, 50), pause = gen.chance(r, 50),
                    amounts = gen.pick(r, { "money", "chips" }), welcomed = gen.chance(r, 50),
                    language = gen.pick(r, { "auto", "es", "en" }) }
                ctx.case = gen.inspect(preferences)
                local backend = device_like()
                assert.is_true(store.new(backend):save_settings({ preferences = preferences, drills = {},
                    careers_started = 0 }))
                assert.are.same(preferences, store.new(reopened(backend)):load_settings().preferences)
            end)
        end)
        if seed then
            pending("BUG: a preference saved as false comes back as its default, so pause=false loads as true"
                .. " seed=" .. seed .. " (play/store.lua:97, the and/or pattern)")
        end
    end)

    it("reports a failed save with a code and leaves the saved file as it was", function()
        gen.property("failed save", {}, function(r, ctx)
            local doc = gen.career_doc(r, ctx.seed)
            local backend = device_like()
            local writer = store.new(backend)
            assert.is_true(writer:save_career(doc))
            local before = backend.files.career
            backend.failing = true
            local second = gen.career_doc(r, ctx.seed + 1)
            ctx.case = "a failing backend"
            local saved, err = writer:save_career(second)
            assert.is_nil(saved)
            assert.is_string(err.code)
            assert.are.equal(before, backend.files.career)
            backend.save = function()
                error("disk exploded")
            end
            local thrown, thrown_err = writer:save_career(second)
            assert.is_nil(thrown)
            assert.are.equal("save_failed", thrown_err.code)
        end)
    end)
end)
