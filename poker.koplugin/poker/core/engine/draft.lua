local util = require("poker/core/util")

local draft = {}

function draft.slice(list, first, last)
    local out = {}
    for i = first, last or #list do
        out[#out + 1] = list[i]
    end
    return out
end

-- The only place a state is copied. Callers mutate the draft and return it as the new state.
function draft.copy(st)
    local out = util.copy(st)
    out.players = {}
    for i, p in ipairs(st.players) do
        out.players[i] = util.copy(p)
    end
    out.log = draft.slice(st.log, 1)
    return out
end

function draft.emit(st, event)
    st.log[#st.log + 1] = event
end

function draft.deal_cards(st, count)
    local dealt = draft.slice(st.deck, 1, count)
    st.deck = draft.slice(st.deck, count + 1)
    return dealt
end

return draft
