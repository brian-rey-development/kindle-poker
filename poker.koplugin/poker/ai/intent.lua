local action_kinds = require("poker/core/engine/action_kinds")
local util = require("poker/core/util")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local intent = {}

-- The only place a wish becomes an action, so every decision ends in something the engine accepts.

function intent.safe(legal)
    if legal[CHECK] then
        return { type = CHECK }
    end
    return { type = FOLD }
end

function intent.call(legal)
    if legal[CALL] then
        return { type = CALL }
    end
    return intent.safe(legal)
end

local function shove(legal)
    if legal[ALL_IN] and legal[ALL_IN] > (legal[CALL] or 0) then
        return { type = ALL_IN }
    end
end

-- Returns nil when no aggressive move exists, and the caller falls back to calling or checking.
function intent.aggress(legal, total)
    local range = legal[BET] or legal[RAISE]
    if not range then
        return shove(legal)
    end
    local amount = util.clamp(util.round(total), range.min, range.max)
    if amount >= range.max then
        return { type = ALL_IN }
    end
    return { type = legal[BET] and BET or RAISE, amount = amount }
end

return intent
