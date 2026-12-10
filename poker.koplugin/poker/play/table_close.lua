local action_kinds = require("poker/core/engine/action_kinds")
local reducer = require("poker/core/engine/reducer")
local session = require("poker/core/engine/session")
local statuses = require("poker/core/engine/statuses")

local table_close = {}

local HERO = session.HUMAN_SEAT
local FOLD = { type = action_kinds.FOLD }
local MAX_PLAY_OUT_STEPS = 200

local function play_out(run)
    for _ = 1, MAX_PLAY_OUT_STEPS do
        if not run.hand or reducer.is_over(run.hand) then
            return
        end
        if run:hero_turn() then
            run:human_act(FOLD)
        else
            run:advance()
        end
    end
end

-- Leaving with a hand running folds it, so no chip is ever left in limbo.
function table_close.run(run)
    if run.hand and not run:hand_finished() then
        play_out(run)
    end
    run:annotate(false)
    local entry, result = run.session.seats[HERO], run.result or {}
    return {
        chips = entry.status == statuses.ACTIVE and entry.stack or 0,
        hands = run.hands,
        placement = result.placement,
        prize = result.prize or 0,
        backer_share = result.backer_share,
        backer = result.backer,
        players = run.field and run.field.entrants or run.session.mode.seats,
    }
end

return table_close
