local draft = require("poker/core/engine/draft")
local evaluator = require("poker/core/evaluator")
local event_types = require("poker/core/engine/event_types")
local pots = require("poker/core/engine/pots")
local seats = require("poker/core/engine/seats")
local streets = require("poker/core/engine/streets")

local settlement = {}

local function top_contributor(players)
    local top, top_total, second_total = nil, 0, 0
    for _, p in ipairs(players) do
        local total = p.total_committed
        if total > top_total then
            top, second_total, top_total = p, top_total, total
        elseif total > second_total then
            second_total = total
        end
    end
    return top, top_total - second_total
end

function settlement.return_uncalled(st)
    local top, excess = top_contributor(st.players)
    if excess == 0 then
        return
    end
    top.stack = top.stack + excess
    top.committed = top.committed - excess
    top.total_committed = top.total_committed - excess
    draft.emit(st, { type = event_types.UNCALLED_RETURNED, seat = top.seat, amount = excess })
end

local function take_rake(st)
    local rake = st.config.rake
    if not rake or #st.board < streets.FLOP_CARDS then
        return
    end
    local net, taken = pots.take_rake(st.pots, rake)
    st.pots = net
    if taken > 0 then
        draft.emit(st, { type = event_types.RAKE_TAKEN, amount = taken })
    end
end

local function pay_award(st, award)
    for i, seat in ipairs(award.winners) do
        local p = st.players[seat]
        p.stack = p.stack + award.shares[i]
    end
    draft.emit(st, {
        type = event_types.POT_AWARDED,
        pot_index = award.pot_index,
        amount = award.amount,
        winners = award.winners,
        shares = award.shares,
    })
end

local function settle(st, values)
    st.pots = pots.build(st.players)
    take_rake(st)
    for _, award in ipairs(pots.award(st.pots, values, seats.clockwise(st))) do
        pay_award(st, award)
    end
    for _, p in ipairs(st.players) do
        p.committed = 0
    end
    st.current_bet, st.to_act = 0, nil
    draft.emit(st, { type = event_types.HAND_ENDED, stacks = seats.stacks(st) })
end

local function hand_value(p, board)
    local hole = p.hole
    return evaluator.evaluate_with_board(hole[1], hole[2], board)
end

function settlement.showdown(st)
    while st.street ~= streets.RIVER do
        streets.open_next(st)
    end
    st.street = streets.SHOWDOWN
    local values = {}
    for _, seat in ipairs(seats.clockwise(st)) do
        local p = st.players[seat]
        if seats.in_hand(p) then
            values[seat] = hand_value(p, st.board)
            draft.emit(st, { type = event_types.SHOWN, seat = seat, cards = p.hole, hand_value = values[seat] })
        end
    end
    settle(st, values)
end

function settlement.finish_uncontested(st)
    settlement.return_uncalled(st)
    local winner = seats.after(st.players, st.button, seats.in_hand)
    settle(st, { [winner.seat] = 0 })
end

return settlement
