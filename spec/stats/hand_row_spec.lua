local fixture = require("fixtures/hand_headsup")
local freeze = require("support/freeze")
local hand_row = require("poker/stats/hand_row")
local util = require("poker/core/util")

local RIVAL = "ch_007"

local function against_a_character()
    local roster = {}
    for index, info in ipairs(fixture.hand_record.roster) do
        roster[index] = index == 2 and { seat = info.seat, name = "Ana Ruiz", character_id = RIVAL } or info
    end
    return util.merge(fixture.hand_record, { id = 7, roster = roster })
end

local function strings_in(value, out)
    if type(value) == "string" then out[#out + 1] = value end
    if type(value) == "table" then
        for _, item in pairs(value) do strings_in(item, out) end
    end
    return out
end

describe("the row of a hand", function()
    it("carries what the screens read about the hero and about each character", function()
        local row = hand_row.row_of(against_a_character())
        assert.are.equal(hand_row.VERSION, row.version)
        assert.are.equal(7, row.summary.id)
        assert.are.equal(150, row.summary.net)
        assert.is_table(row.hero)
        assert.is_table(row.rivals[RIVAL])
    end)

    it("holds ids and numbers only, never a name or a sentence", function()
        for _, text in ipairs(strings_in(hand_row.row_of(against_a_character()), {})) do
            assert.is_nil(text:find("%s"), text)
        end
    end)

    it("leaves the hand as it was", function()
        local record = against_a_character()
        local before = freeze.deep_copy(record)
        hand_row.row_of(record)
        assert.are.same(before, record)
    end)
end)
