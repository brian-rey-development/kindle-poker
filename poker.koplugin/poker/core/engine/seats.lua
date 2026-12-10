local statuses = require("poker/core/engine/statuses")

local seats = {}

seats.MIN_PLAYERS = 2
seats.HEADS_UP = 2

function seats.is_seated(p)
    return p.status ~= statuses.OUT
end

function seats.in_hand(p)
    return p.status == statuses.ACTIVE or p.status == statuses.ALL_IN
end

function seats.can_act(p)
    return p.status == statuses.ACTIVE
end

function seats.count(players, predicate)
    local n = 0
    for _, p in ipairs(players) do
        if predicate(p) then
            n = n + 1
        end
    end
    return n
end

-- Walks the table clockwise starting after seat and may come back to seat itself last.
function seats.after(players, seat, predicate)
    local n = #players
    for step = 1, n do
        local p = players[(seat - 1 + step) % n + 1]
        if predicate(p) then
            return p
        end
    end
end

function seats.stacks(st)
    local out = {}
    for i, p in ipairs(st.players) do
        out[i] = p.stack
    end
    return out
end

function seats.clockwise(st)
    local order, seat = {}, st.button
    for _ = 1, #st.players do
        seat = seat % #st.players + 1
        order[#order + 1] = seat
    end
    return order
end

return seats
