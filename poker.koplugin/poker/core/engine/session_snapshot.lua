local session_rngs = require("poker/core/engine/session_rngs")
local session_seats = require("poker/core/engine/session_seats")
local util = require("poker/core/util")

local session_snapshot = {}

local SNAPSHOT_VERSION = 1

function session_snapshot.fresh(mode, roster, rngs, previous_button)
    return {
        version = SNAPSHOT_VERSION,
        mode = util.deep_copy(mode),
        seats = session_seats.build(mode, roster),
        button = previous_button,
        hand_number = 0,
        level = 1,
        hands_in_level = 0,
        rngs = rngs,
        moods = {},
        over = false,
    }
end

local function valid_moods(moods)
    if type(moods) ~= "table" then
        return false
    end
    for seat, heat in pairs(moods) do
        if type(seat) ~= "number" or type(heat) ~= "number" or heat < 0 or heat > 1 then
            return false
        end
    end
    return true
end

function session_snapshot.restore(t)
    local valid = type(t) == "table" and t.version == SNAPSHOT_VERSION and type(t.mode) == "table"
        and type(t.seats) == "table" and #t.seats == t.mode.seats and session_rngs.valid(t.rngs)
        and valid_moods(t.moods)
    if not valid then
        return util.fail("invalid_snapshot")
    end
    return util.deep_copy(t)
end

return session_snapshot
