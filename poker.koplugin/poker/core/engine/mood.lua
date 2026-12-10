local evaluator = require("poker/core/evaluator")
local event_types = require("poker/core/engine/event_types")
local hand_log = require("poker/core/engine/hand_log")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local mood = {}

local BIG_LOSS_BB = 30
local BAD_BEAT_LOSS_BB = 10
local BAD_BEAT_HEAT = 0.75
local FULL_HEAT = 1
local COOL_STEP = 0.0625
local BAD_BEAT_HANDS = { straight = true, flush = true, full_house = true, quads = true, straight_flush = true }

local function beaten_seats(log)
    local winners, beaten = hand_log.winners(log), {}
    for _, event in ipairs(log) do
        local strong = event.type == event_types.SHOWN and BAD_BEAT_HANDS[evaluator.category(event.hand_value)]
        if strong and not winners[event.seat] then
            beaten[event.seat] = true
        end
    end
    return beaten
end

local function heat_after(previous, lost_bb, beaten)
    local cooled = math.max(0, previous - COOL_STEP)
    if lost_bb >= BIG_LOSS_BB then
        return FULL_HEAT
    end
    if beaten and lost_bb >= BAD_BEAT_LOSS_BB then
        return math.max(cooled, BAD_BEAT_HEAT)
    end
    return cooled
end

function mood.heat(moods, seat)
    return moods[seat] or 0
end

-- Heat is a seat's mood from 0 to 1. It jumps after a big loss or a beaten strong hand at showdown, and cools by
-- a fixed step for every hand the seat plays. Seats that sat the hand out keep what they had.
function mood.after_hand(moods, hand)
    local out, beaten = util.copy(moods), beaten_seats(hand.log)
    for seat, player in ipairs(hand.players) do
        if player.status ~= statuses.OUT then
            local lost = (hand.log[1].stacks[seat] - player.stack) / hand.config.big_blind
            local heat = heat_after(mood.heat(moods, seat), lost, beaten[seat])
            out[seat] = heat > 0 and heat or nil
        end
    end
    return out
end

return mood
