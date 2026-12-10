local state = require("poker/core/engine/state")

local actions = {}

-- The kinds that an acted event records for a move that raises the bet level.
actions.AGGRESSIVE = { bet = true, raise = true }

-- A seat that already acted is only reopened once the bet level has grown by a full raise
-- since it last acted, which also counts several short all-ins that add up to one.
local function can_aggress(st, p)
    if state.count(st.players, state.can_act) < 2 then
        return false
    end
    return p.last_seen_bet == nil or st.current_bet - p.last_seen_bet >= st.min_raise
end

local function add_range(legal, st, top)
    local minimum = st.current_bet + st.min_raise
    if top < minimum then
        return
    end
    legal[st.current_bet == 0 and "bet" or "raise"] = { min = minimum, max = top }
end

function actions.legal(st)
    local p = st.to_act and st.players[st.to_act]
    if not p then
        return { fold = false, check = false }
    end
    local top = p.stack + p.committed
    local legal = { fold = true, check = p.committed == st.current_bet }
    if st.current_bet > p.committed then
        legal.call = math.min(st.current_bet, top)
    end
    local aggressive = can_aggress(st, p)
    if aggressive then
        add_range(legal, st, top)
    end
    if aggressive or top <= st.current_bet then
        legal.all_in = top
    end
    return legal
end

return actions
