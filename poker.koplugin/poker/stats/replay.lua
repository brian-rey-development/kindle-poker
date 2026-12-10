local action_kinds = require("poker/core/engine/action_kinds")
local event_types = require("poker/core/engine/event_types")
local facts = require("poker/stats/facts")
local state = require("poker/core/engine/state")
local verdicts = require("poker/core/verdicts")

local replay = {}

replay.BLIND_ACTION = "blind"

local function new_street(name, board)
    return { street = name, board = board, actions = {}, pot = 0 }
end

local function with_cards(board, cards)
    local out = { unpack(board) }
    for _, card in ipairs(cards) do out[#out + 1] = card end
    return out
end

local function add_action(run, action)
    run.current.actions[#run.current.actions + 1] = action
end

local function on_blind(run, event)
    run.pot = run.pot + event.amount
    if event.kind == event_types.BLIND.ANTE then return end
    add_action(run, { seat = event.seat, action = replay.BLIND_ACTION, amount = event.amount })
end

local function on_acted(run, event)
    run.pot = run.pot + event.added
    local called = event.action == action_kinds.CALL
    add_action(run, {
        seat = event.seat, action = event.action, amount = called and event.added or event.to,
        all_in = event.all_in == true,
    })
end

local function on_street(run, event)
    run.current.pot = run.pot
    run.current = new_street(event.street, with_cards(run.current.board, event.cards))
    run.streets[#run.streets + 1] = run.current
end

local function on_awarded(run, event)
    run.awards[#run.awards + 1] = { winners = event.winners, amount = event.amount }
end

local function on_hole(run, event)
    if event.seat == run.hero_seat then run.hero_cards = event.cards end
end

local HANDLERS = {
    [event_types.BLIND_POSTED] = on_blind,
    [event_types.ACTED] = on_acted,
    [event_types.STREET_DEALT] = on_street,
    [event_types.POT_AWARDED] = on_awarded,
    [event_types.HOLE_DEALT] = on_hole,
    [event_types.UNCALLED_RETURNED] = function(run, event) run.pot = run.pot - event.amount end,
}

function replay.build(record, hero_seat)
    local run = { streets = { new_street(state.PREFLOP, {}) }, awards = {}, pot = 0, hero_seat = hero_seat }
    run.current = run.streets[1]
    for _, event in ipairs(record.events) do
        local handler = HANDLERS[event.type]
        if handler then handler(run, event) end
    end
    run.current.pot = run.pot
    local summary = facts.summarize(record.events, hero_seat)
    run.net, run.big_blind = summary.net, summary.big_blind
    return run
end

-- The hero's result of a finished hand, and nil while the hand has no start or no end.
function replay.net(events, hero_seat)
    local summary = facts.summarize(events, hero_seat)
    if summary.start_stack == nil or summary.end_stack == nil then return nil end
    return summary.net
end

function replay.reviews_by_street(record)
    local out = {}
    for _, review in ipairs(record.review or {}) do
        out[review.street] = out[review.street] or {}
        table.insert(out[review.street], review)
    end
    return out
end

-- Hands saved without a coach review answer nil, so the screens can tell "not reviewed" from "no doubts".
function replay.flagged(record)
    if not record.review then return nil end
    for _, review in ipairs(record.review) do
        if review.verdict ~= verdicts.GOOD then return true end
    end
    return false
end

return replay
