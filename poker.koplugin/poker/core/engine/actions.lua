local action_kinds = require("poker/core/engine/action_kinds")
local seats = require("poker/core/engine/seats")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

local actions = {}

-- A seat that already acted is only reopened once the bet level has grown by a full raise
-- since it last acted, which also counts several short all-ins that add up to one.
local function can_aggress(st, p)
    if seats.count(st.players, seats.can_act) < 2 then
        return false
    end
    return p.last_seen_bet == nil or st.current_bet - p.last_seen_bet >= st.min_raise
end

local function add_range(legal, st, top)
    local minimum = st.current_bet + st.min_raise
    if top < minimum then
        return
    end
    legal[st.current_bet == 0 and BET or RAISE] = { min = minimum, max = top }
end

function actions.none()
    return { [FOLD] = false, [CHECK] = false }
end

function actions.legal(st)
    local p = st.to_act and st.players[st.to_act]
    if not p then
        return actions.none()
    end
    local top = p.stack + p.committed
    local legal = { [FOLD] = true, [CHECK] = p.committed == st.current_bet }
    if st.current_bet > p.committed then
        legal[CALL] = math.min(st.current_bet, top)
    end
    local aggressive = can_aggress(st, p)
    if aggressive then
        add_range(legal, st, top)
    end
    if aggressive or top <= st.current_bet then
        legal[ALL_IN] = top
    end
    return legal
end

return actions
