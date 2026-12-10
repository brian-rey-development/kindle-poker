local hand_record = require("poker/stats/hand_record")
local ui_env = require("support/ui_env")
local play_env = require("support/play_env")
local ladder = require("support/ladder")
local memory_storage = require("support/memory_storage")

local HANDS = 6
local POSITIONS = { BTN = true, SB = true, BB = true, UTG = true, HJ = true, CO = true }

local function played(hands)
    return ui_env.played_game(hands)
end

local function stripped(record)
    local out = {}
    for key, value in pairs(record) do out[key] = value end
    for _, key in ipairs({ "venue_id", "day", "run_id", "position", "hero_hand", "pot", "hero_all_in" }) do
        out[key] = nil
    end
    return out
end

describe("the hand record context", function()
    it("keeps the table, the day, the run and the position of every hand played at a table", function()
        local game = played(HANDS)
        for _, record in ipairs(game:records()) do
            assert.are.equal(ladder.HOME, record.venue_id)
            assert.are.equal(1, record.run_id)
            assert.is_true(record.day >= 1)
            assert.is_true(POSITIONS[record.position], tostring(record.position))
            assert.is_true(record.pot > 0)
            assert.are.equal("boolean", type(record.hero_all_in))
        end
    end)

    it("names the hero hand only when the hero showed down", function()
        local game = played(HANDS * 3)
        for _, record in ipairs(game:records()) do
            local showed = false
            for _, event in ipairs(record.events) do
                showed = showed or (event.type == "shown" and event.seat == 1)
            end
            assert.are.equal(showed, record.hero_hand ~= nil)
        end
    end)

    it("builds a record without context when no table is given", function()
        local record = hand_record.build(1, { hand_number = 1, log = {} }, "cash", {})
        assert.is_nil(record.venue_id)
        assert.is_nil(record.position)
    end)

    it("still summarizes and shows records saved before the context existed", function()
        local game = played(HANDS)
        local old = {}
        for _, record in ipairs(game:records()) do old[#old + 1] = stripped(record) end
        local backend = memory_storage.new()
        local legacy = play_env.new_game(backend)
        for index = #old, 1, -1 do assert(legacy:append_history(old[index])) end
        local api = ui_env.gateway(legacy)
        local summaries = api.load("history").summaries
        assert.are.equal(#old, #summaries)
        for _, summary in ipairs(summaries) do
            assert.is_nil(summary.position)
            assert.is_false(summary.bookmarked)
            assert.is_true(summary.pot >= 0)
        end
        assert.is_not_nil(ui_env.page(api, "hand", { id = old[1].id }))
    end)
end)
