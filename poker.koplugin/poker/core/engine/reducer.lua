local action_kinds = require("poker/core/engine/action_kinds")
local actions = require("poker/core/engine/actions")
local draft = require("poker/core/engine/draft")
local event_types = require("poker/core/engine/event_types")
local state = require("poker/core/engine/state")
local statuses = require("poker/core/engine/statuses")
local util = require("poker/core/util")

local FOLD, CHECK, CALL = action_kinds.FOLD, action_kinds.CHECK, action_kinds.CALL
local BET, RAISE, ALL_IN = action_kinds.BET, action_kinds.RAISE, action_kinds.ALL_IN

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
    if not util.is_whole(amount) or amount < range.min or amount > range.max then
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
        return CALL
    end
    return st.current_bet == 0 and BET or RAISE
end

local RESOLVERS = {
    [FOLD] = function(_, legal, p)
        return allow(legal[FOLD], FOLD, p.committed)
    end,
    [CHECK] = function(_, legal, p)
        return allow(legal[CHECK], CHECK, p.committed)
    end,
    [CALL] = function(_, legal)
        return allow(legal[CALL], CALL, legal[CALL])
    end,
    [BET] = ranged(BET),
    [RAISE] = ranged(RAISE),
    [ALL_IN] = function(st, legal)
        return allow(legal[ALL_IN], legal[ALL_IN] and all_in_kind(st, legal[ALL_IN]), legal[ALL_IN])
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
        p.status = statuses.ALL_IN
    end
    raise_level(st, total)
    p.last_seen_bet = st.current_bet
    return added
end

local function perform(st, p, kind, total, reason)
    local added = 0
    if kind == FOLD then
        p.status = statuses.FOLDED
    else
        added = commit(st, p, total)
    end
    draft.emit(st, {
        type = event_types.ACTED,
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
    local next_state = draft.copy(st)
    local first_new = #next_state.log + 1
    perform(next_state, next_state.players[seat], kind, outcome, action.reason)
    state.advance(next_state, seat)
    return next_state, draft.slice(next_state.log, first_new)
end

function reducer.is_over(st)
    return st.to_act == nil
end

return reducer
