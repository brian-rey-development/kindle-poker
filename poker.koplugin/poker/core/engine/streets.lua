local draft = require("poker/core/engine/draft")
local event_types = require("poker/core/engine/event_types")
local pots = require("poker/core/engine/pots")
local util = require("poker/core/util")

local streets = {}

local FLOP_CARDS = 3
local PREFLOP, FLOP, TURN, RIVER, SHOWDOWN = "preflop", "flop", "turn", "river", "showdown"
local NEXT_STREET = { [PREFLOP] = FLOP, [FLOP] = TURN, [TURN] = RIVER }
local STREET_CARDS = { [FLOP] = FLOP_CARDS, [TURN] = 1, [RIVER] = 1 }

streets.FLOP_CARDS = FLOP_CARDS
streets.PREFLOP, streets.FLOP, streets.TURN, streets.RIVER, streets.SHOWDOWN = PREFLOP, FLOP, TURN, RIVER, SHOWDOWN
streets.ORDER = { PREFLOP, FLOP, TURN, RIVER }

function streets.open_next(st)
    local street = NEXT_STREET[st.street]
    local dealt = draft.deal_cards(st, STREET_CARDS[street])
    local board = util.copy(st.board)
    for _, card in ipairs(dealt) do
        board[#board + 1] = card
    end
    st.board, st.street = board, street
    st.current_bet, st.min_raise = 0, st.config.big_blind
    for _, p in ipairs(st.players) do
        p.last_seen_bet = nil
    end
    draft.emit(st, { type = event_types.STREET_DEALT, street = street, cards = dealt })
end

function streets.collect(st)
    for _, p in ipairs(st.players) do
        p.committed = 0
    end
    st.current_bet = 0
    st.pots = pots.build(st.players)
end

return streets
