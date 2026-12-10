local state = require("poker/core/engine/state")
local actions = require("poker/core/engine/actions")
local util = require("poker/core/util")

local reducer = {}

local function allow(permitted, kind, total)
    if permitted then
        return kind, total
    end
    return util.fail("illegal_action")
end

local function in_range(range, amount)
    if not range then
        return util.fail("illegal_action")
    end
    local is_whole = type(amount) == "number" and amount == math.floor(amount)
    if not is_whole or amount < range.min or amount > range.max then
        return util.fail("invalid_amount")
    end
    return amount
end

local function ranged(kind)
    return function(_, legal, _, action)
        local total, err = in_range(legal[kind], action.amount)
        if not total then
            return nil, err
        end
        return kind, total
    end
end

local function all_in_kind(st, total)
    if total <= st.current_bet then
        return "call"
    end
    return st.current_bet == 0 and "bet" or "raise"
end

local RESOLVERS = {
    fold = function(_, legal, p)
        return allow(legal.fold, "fold", p.committed)
    end,
    check = function(_, legal, p)
        return allow(legal.check, "check", p.committed)
    end,
    call = function(_, legal)
        return allow(legal.call, "call", legal.call)
    end,
    bet = ranged("bet"),
    raise = ranged("raise"),
    all_in = function(st, legal)
        return allow(legal.all_in, legal.all_in and all_in_kind(st, legal.all_in), legal.all_in)
    end,
}

local function resolve(st, seat, action)
    if st.to_act == nil then
        return util.fail("hand_over")
    end
    if seat ~= st.to_act then
        return util.fail("not_your_turn")
    end
    local resolver = type(action) == "table" and RESOLVERS[action.type]
    if not resolver then
        return util.fail("unknown_action")
    end
    return resolver(st, actions.legal(st), st.players[seat], action)
end

local function raise_level(st, total)
    if total <= st.current_bet then
        return
    end
    local size = total - st.current_bet
    if size >= st.min_raise then
        st.min_raise = size
    end
    st.current_bet = total
end

local function commit(st, p, total)
    local added = total - p.committed
    p.stack, p.committed = p.stack - added, total
    p.total_committed = p.total_committed + added
    if p.stack == 0 then
        p.status = "all_in"
    end
    raise_level(st, total)
    p.last_seen_bet = st.current_bet
    return added
end

local function perform(st, p, kind, total, reason)
    local added = 0
    if kind == "fold" then
        p.status = "folded"
    else
        added = commit(st, p, total)
    end
    state.emit(st, {
        type = "acted",
        seat = p.seat,
        action = kind,
        to = p.committed,
        added = added,
        stack_after = p.stack,
        reason = reason,
        all_in = (p.stack == 0 and added > 0) or nil,
    })
end

function reducer.apply(st, seat, action)
    local kind, outcome = resolve(st, seat, action)
    if not kind then
        return util.fail(outcome.code, { seat = seat, action = action })
    end
    local draft = state.draft(st)
    local first_new = #draft.log + 1
    perform(draft, draft.players[seat], kind, outcome, action.reason)
    state.advance(draft, seat)
    return draft, state.slice(draft.log, first_new)
end

function reducer.is_over(st)
    return st.to_act == nil
end

return reducer
