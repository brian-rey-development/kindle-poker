local replay = {}

local PREFLOP = "preflop"
local BLIND_ANTE = "ante"

local function new_street(name, board)
    return { street = name, board = board, actions = {}, pot = 0 }
end

local function append(list, extra)
    local out = {}
    for index, item in ipairs(list) do out[index] = item end
    for _, item in ipairs(extra) do out[#out + 1] = item end
    return out
end

local function handlers(run)
    local function blind(event)
        run.pot = run.pot + event.amount
        if event.kind == BLIND_ANTE then return end
        run.current.actions[#run.current.actions + 1] = { seat = event.seat, action = "blind", amount = event.amount }
    end
    local function acted(event)
        run.pot = run.pot + event.added
        run.current.actions[#run.current.actions + 1] = {
            seat = event.seat, action = event.action, amount = event.action == "call" and event.added or event.to,
            all_in = event.all_in == true,
        }
    end
    local function street_dealt(event)
        run.current.pot = run.pot
        run.current = new_street(event.street, append(run.current.board, event.cards))
        run.streets[#run.streets + 1] = run.current
    end
    return {
        blind_posted = blind, acted = acted, street_dealt = street_dealt,
        uncalled_returned = function(event) run.pot = run.pot - event.amount end,
        hole_dealt = function(event)
            if event.seat == run.hero_seat then run.hero_cards = event.cards end
        end,
        shown = function(event) run.shown[event.seat] = event.cards end,
        pot_awarded = function(event)
            run.awards[#run.awards + 1] = { winners = event.winners, amount = event.amount }
        end,
        hand_started = function(event)
            run.start_stack = event.stacks[run.hero_seat]
            run.big_blind = event.config and event.config.big_blind or nil
        end,
        hand_ended = function(event) run.end_stack = event.stacks[run.hero_seat] end,
    }
end

function replay.build(record, hero_seat)
    local run = { streets = { new_street(PREFLOP, {}) }, awards = {}, shown = {}, pot = 0, hero_seat = hero_seat }
    run.current = run.streets[1]
    local on = handlers(run)
    for _, event in ipairs(record.events) do
        local handler = on[event.type]
        if handler then handler(event) end
    end
    run.current.pot = run.pot
    run.net = (run.end_stack or 0) - (run.start_stack or 0)
    return run
end

function replay.reviews_by_street(record)
    local out = {}
    for _, review in ipairs(record.review or {}) do
        out[review.street] = out[review.street] or {}
        table.insert(out[review.street], review)
    end
    return out
end

local VERDICT_GOOD = "good"

-- Hands saved without a coach review answer nil, so the screens can tell "not reviewed" from "no doubts".
function replay.flagged(record)
    if not record.review then return nil end
    for _, review in ipairs(record.review) do
        if review.verdict ~= VERDICT_GOOD then return true end
    end
    return false
end

return replay
