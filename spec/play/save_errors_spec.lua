local ladder = require("support/ladder")
local live_source = require("poker/ui/live_source")
local memory_storage = require("support/memory_storage")
local play_env = require("support/play_env")

local MAX_STEPS = 200

local function seated()
    local backend = memory_storage.new()
    local run = assert(play_env.new_game(backend):sit(ladder.HOME, ladder.HOME_BUY_IN))
    run:advance()
    return backend, run
end

local function call_or_check(run)
    return { type = run:legal().check and "check" or "call" }
end

describe("a save that fails during a hand", function()
    it("is returned by the hero action that has to write it, with the events the table already made", function()
        local backend, run = seated()
        backend.failing = true
        local events, err, moved = run:human_act(call_or_check(run))
        assert.is_nil(events)
        assert.are.equal("write_failed", err.code)
        assert.is_table(moved)
    end)

    it("is returned by the advance that has to write the bot moves", function()
        local backend, run = seated()
        backend.failing = true
        local events, err, moved = run:advance()
        assert.is_nil(events)
        assert.are.equal("write_failed", err.code)
        assert.is_table(moved)
    end)

    it("is returned by the hero action that ends a hand", function()
        local backend, run = seated()
        local policy = play_env.policy(3, "mixed")
        for _ = 1, MAX_STEPS do
            if run:hand_finished() then assert(run:next_hand()) end
            run:advance()
            if run:hero_turn() then
                backend.failing = true
                local events, err = run:human_act(policy.choose(run:legal()))
                backend.failing = false
                if run:hand_finished() then
                    assert.is_nil(events)
                    assert.are.equal("write_failed", err.code)
                    return
                end
            end
        end
        error("no hero action ended a hand")
    end)

    it("is written again by the flush of the next suspend, so the settled hand reaches the disk", function()
        local backend, run = seated()
        local save, failed = backend.save, false
        backend.save = function(name, data, options)
            local settling = name == "career" and data.table and data.table.snapshot.hand == nil
            if settling and not failed then
                failed = true
                return nil, { code = "write_failed" }
            end
            return save(name, data, options)
        end
        local policy = play_env.policy(3, "mixed")
        for _ = 1, MAX_STEPS do
            if run:hero_turn() then run:human_act(policy.choose(run:legal())) else run:advance() end
            if run:hand_finished() then break end
        end
        assert.is_true(failed)
        assert.is_true(run:flush())
        assert.are.equal(run.game:career().hands, backend.load("career").career.hands)
    end)

    it("still gives the table screen a frame to paint", function()
        local backend, run = seated()
        local source = live_source.new(run, function() return false end)
        backend.failing = true
        assert.is_table(source:human_act(call_or_check(run)).state)
    end)
end)
